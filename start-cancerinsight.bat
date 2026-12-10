<# :
@echo off
rem ======================================================================
rem  CancerInsight - set up the database and start the site.
rem  Double-click this file. It runs the PowerShell part below in this window.
rem ======================================================================
setlocal
cd /d "%~dp0"
title CancerInsight
set "CI_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:CI_SELF); $i=$t.LastIndexOf('#CI_PS_START'); iex $t.Substring($i)"
echo.
pause
exit /b
#>
#CI_PS_START
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $env:CI_SELF
Set-Location -LiteralPath $root
[Environment]::CurrentDirectory = $root

function Say([string]$text, [string]$colour = 'Gray') { Write-Host $text -ForegroundColor $colour }
function Fail([string]$text) { Say ''; Say $text 'Red'; exit 1 }

function Find-Exe([string]$name, [string[]]$patterns) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    foreach ($p in $patterns) {
        $hit = Get-ChildItem -Path $p -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Port-Listening([int]$port) {
    try { $c = New-Object Net.Sockets.TcpClient; $c.Connect('localhost', $port); $c.Close(); return $true }
    catch { return $false }
}

Clear-Host
Say ''
Say '  CancerInsight setup' 'Cyan'
Say '  -------------------' 'Cyan'
Say ''

# --- 1. Find the MySQL client and PHP ------------------------------------
$mysql = Find-Exe 'mysql' @(
    'C:\xampp\mysql\bin\mysql.exe',
    'C:\Program Files\MySQL\MySQL Server *\bin\mysql.exe',
    'C:\Program Files\MariaDB *\bin\mysql.exe',
    'C:\MAMP\bin\mysql\bin\mysql.exe',
    'C:\wamp64\bin\mysql\mysql*\bin\mysql.exe')
while (-not $mysql) {
    Say '  Could not find the MySQL client (mysql.exe).' 'Yellow'
    $typed = Read-Host '  Paste the full path to mysql.exe (or press Enter to quit)'
    if (-not $typed) { Fail '  Setup cancelled.' }
    $typed = $typed.Trim('"', ' ')
    if (Test-Path -LiteralPath $typed) { $mysql = $typed }
}

$php = Find-Exe 'php' @(
    'C:\xampp\php\php.exe',
    "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\PHP.PHP*\php.exe",
    'C:\php\php.exe',
    'C:\tools\php*\php.exe',
    'C:\MAMP\bin\php\php*\php.exe')
while (-not $php) {
    Say '  Could not find PHP (php.exe).' 'Yellow'
    $typed = Read-Host '  Paste the full path to php.exe (or press Enter to quit)'
    if (-not $typed) { Fail '  Setup cancelled.' }
    $typed = $typed.Trim('"', ' ')
    if (Test-Path -LiteralPath $typed) { $php = $typed }
}

# PHP needs the pdo_mysql extension. Some installs (e.g. winget) have no php.ini,
# so switch the extensions on from the command line if they are not loaded.
$phpArgs = @()
$modules = & $php -m 2>$null
if (-not ($modules -contains 'pdo_mysql')) {
    $ext = Join-Path (Split-Path -Parent $php) 'ext'
    $phpArgs += @('-d', "extension_dir=`"$ext`"", '-d', 'extension=pdo_mysql', '-d', 'extension=mbstring')
}

Say "  MySQL client: $mysql" 'DarkGray'
Say "  PHP:          $php" 'DarkGray'
Say ''

# --- 2. Make sure MySQL is running ---------------------------------------
Say '  Before continuing, make sure your MySQL server is running' 'White'
Say '  (XAMPP: press Start next to MySQL in the XAMPP Control Panel;' 'White'
Say '   MySQL Server: the "MySQL80" Windows service should be running).' 'White'
Say ''
Read-Host '  Press Enter when MySQL is running' | Out-Null

# --- 3. Ask for the root password until it works ------------------------
$cnf = Join-Path $env:TEMP ("ci-" + [guid]::NewGuid().ToString('N') + '.cnf')
$utf8 = New-Object Text.UTF8Encoding($false)
$password = $null

try {
    while ($true) {
        Say ''
        $secure = Read-Host '  Enter your MySQL root password (press Enter if it has none)' -AsSecureString
        $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
        $typed = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)

        $q = [char]34
        $escaped = $typed.Replace('\', '\\').Replace([string]$q, '\' + $q)
        [IO.File]::WriteAllText($cnf, "[client]`r`nuser=root`r`npassword=$q$escaped$q`r`n", $utf8)

        $out = (& $mysql "--defaults-extra-file=$cnf" -e 'SELECT 1' 2>&1 | Out-String)
        if ($LASTEXITCODE -eq 0) { $password = $typed; break }

        if ($out -match '1045|Access denied') {
            Say '  That password was not accepted. Please try again.' 'Yellow'
        } elseif ($out -match '2003|2002|Can.t connect') {
            Say '  Could not connect to MySQL. It does not seem to be running.' 'Yellow'
            Read-Host '  Start MySQL, then press Enter to try again' | Out-Null
        } else {
            Say '  MySQL said:' 'Yellow'
            Say ('  ' + $out.Trim()) 'Yellow'
        }
    }

    Say ''
    Say '  Password accepted.' 'Green'
    Say ''
    Say '  ==================================================================' 'Cyan'
    Say '   Please keep this window open while everything sets up.' 'Cyan'
    Say '   Loading the data takes about 1-2 minutes. The site will open in' 'Cyan'
    Say '   your browser when it is ready, and this window must stay open for' 'Cyan'
    Say '   as long as you use the site.' 'Cyan'
    Say '  ==================================================================' 'Cyan'
    Say ''

    # --- 4. Save the password for the site (config/config.php) ------------
    $phpPass = $password.Replace('\', '\\').Replace("'", "\'")
    $config = "<?php`r`nreturn [`r`n    'host'   => 'localhost',`r`n    'dbname' => 'cancerinsight',`r`n    'user'   => 'root',`r`n    'pass'   => '$phpPass',`r`n];`r`n"
    [IO.File]::WriteAllText((Join-Path $root 'config\config.php'), $config, $utf8)

    # --- 5. Load the database ---------------------------------------------
    $load = $true
    $exists = (& $mysql "--defaults-extra-file=$cnf" -N -e "SHOW DATABASES LIKE 'cancerinsight'" 2>$null | Out-String).Trim()
    if ($exists) {
        Say '  The cancerinsight database already exists.' 'White'
        $answer = Read-Host '  Reload it from scratch? This resets any changes made on the site. (Y/N)'
        $load = $answer -match '^[Yy]'
        Say ''
    }

    if ($load) {
        $steps = @(
            @('database/schema.sql',                                'Creating the database'),
            @('database/generated/01_tcga_data.sql',                'Loading patients, genes and mutations (the slow step)'),
            @('database/generated/02_predictions.sql',              'Loading the model predictions'),
            @('database/migrations/002_assessments_and_reports.sql','Adding the oncologist workflow tables'),
            @('database/demo_setup.sql',                            'Adding the demo accounts'))
        $n = 0
        foreach ($s in $steps) {
            $n++
            Say ("  [$n/" + $steps.Count + '] ' + $s[1] + '...') 'White'
            if (-not (Test-Path -LiteralPath (Join-Path $root $s[0]))) { Fail ('  Missing file: ' + $s[0]) }
            $out = (& $mysql "--defaults-extra-file=$cnf" '--default-character-set=utf8mb4' -e ('source ' + $s[0]) 2>&1 | Out-String)
            if ($LASTEXITCODE -ne 0) {
                Say $out 'Red'
                Fail ('  Loading ' + $s[0] + ' failed. The message above says why.')
            }
        }
        Say '  Database ready.' 'Green'
    } else {
        Say '  Keeping the existing database.' 'White'
    }
}
finally {
    Remove-Item -LiteralPath $cnf -ErrorAction SilentlyContinue
}

# --- 6. Start the site and open the login page ---------------------------
$port = 8000
while (Port-Listening $port) { $port++ }
$url = "http://localhost:$port/"

Say ''
$server = Start-Process -FilePath $php -ArgumentList ($phpArgs + @('-S', "localhost:$port", '-t', 'public\pages')) -NoNewWindow -PassThru
for ($i = 0; $i -lt 40 -and -not (Port-Listening $port); $i++) { Start-Sleep -Milliseconds 250 }
Start-Process $url

Say '  ==================================================================' 'Green'
Say "   CancerInsight is running at $url" 'Green'
Say '   Keep this window open while you use the site.' 'Green'
Say '   Close this window (or press Ctrl+C) to stop it.' 'Green'
Say '' 'Green'
Say '   Logins (password for all: CancerInsight1!)' 'Green'
Say '     Researcher  iris.calloway@cancerinsight.test' 'Green'
Say '     Oncologist  amara.okafor@cancerinsight.test' 'Green'
Say '     Patient     patient1@cancerinsight.test  (also patient2, patient3)' 'Green'
Say '  ==================================================================' 'Green'
Say ''
$server.WaitForExit()
