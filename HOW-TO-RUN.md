# CancerInsight: how to run it

CancerInsight is a cancer-mutation portal for three kinds of user: **patients**, **oncologists**
and **researchers**. It runs on PHP 8 and MySQL/MariaDB (XAMPP on Windows, or MAMP on macOS).
The data is the TCGA 2,000 matched-profiles dataset: 2,000 patients across 33 cancer types,
with two model versions' predictions for every patient.

Setup takes about 5 minutes. Retraining the model is optional and covered at the end.

> **GitHub portfolio copy:** `database/generated/` and `ml/data/` are intentionally excluded
> from Git. The database commands below assume the generated SQL files exist locally. On a fresh
> clone, obtain the authorized TCGA 2,000 matched-profiles package and build those SQL files
> using `database/README.md` before loading the database. Do not commit the raw dataset or local
> database credentials.

---

## Quick start on Windows: `start-cancerinsight.bat`

You need MySQL (or MariaDB) and PHP 8 installed. XAMPP gives you both.

1. Start MySQL (XAMPP Control Panel: **Start** next to MySQL).
2. Double-click **`start-cancerinsight.bat`** in this folder.
3. It finds `mysql.exe` and `php.exe`, asks you to confirm MySQL is running, and then asks for
   your MySQL root password. Press Enter if there isn't one, which is the XAMPP default. If the
   password is wrong it asks again.
4. Once the password is accepted, keep the window open. The script saves the password in
   `config/config.php`, loads the five database files (about 1–2 minutes), starts the site, and
   opens the login page in your browser.
5. Leave the window open while you use the site. Closing it stops the site.

If you run it again, it asks whether to reload the database or keep the existing one. The
manual steps below do the same thing by hand, and they are the way to run the site on macOS
or under Apache.

---

## 1. Put the folder in the web server

1. Install XAMPP (PHP 8 or later) and start **Apache** and **MySQL** in the XAMPP Control Panel.
2. Copy this whole folder, `biom9450-cancer-portal`, into `C:\xampp\htdocs\`.
3. `config/config.php` uses XAMPP's defaults (user `root`, no password, database `cancerinsight`).
   If your MySQL root user has a password, put it in `'pass'`.

## 2. Load the database

Open a terminal **in the `biom9450-cancer-portal` folder** and run these five commands in order.
The data files are too large for phpMyAdmin's upload limit, so use the command line.

```
C:\xampp\mysql\bin\mysql -u root < database\schema.sql
C:\xampp\mysql\bin\mysql -u root < database\generated\01_tcga_data.sql
C:\xampp\mysql\bin\mysql -u root < database\generated\02_predictions.sql
C:\xampp\mysql\bin\mysql -u root < database\migrations\002_assessments_and_reports.sql
C:\xampp\mysql\bin\mysql -u root < database\demo_setup.sql
```

(Add `-p` after `-u root` if your root user has a password. On macOS with MAMP, use
`/Applications/MAMP/Library/bin/mysql -u root -proot` and forward slashes.)

| File | What it does |
|---|---|
| `schema.sql` | Creates the empty `cancerinsight` database (drops it first, so this also resets everything) |
| `generated/01_tcga_data.sql` | 33 cancer types, genes, mutations, 2,000 patients, diagnoses, samples, and the staff accounts |
| `generated/02_predictions.sql` | Two predictions per patient (two model versions), each with all 33 probabilities |
| `migrations/002_…sql` | Tables for the oncologist workflow: care teams, clinical assessments, reports |
| `demo_setup.sql` | Oncologist dashboard tables, each patient's oncologist, and three demo patient logins |

The last command prints the three demo patient logins when it finishes.

## 3. Open the site

<http://localhost/biom9450-cancer-portal/public/pages/> (opens on the login page)

Pick the role on the login page, and use one of these accounts.
Every account's password is **`CancerInsight1!`**

| Role | Email | Notes |
|---|---|---|
| Researcher | `iris.calloway@cancerinsight.test` | Also `daniel.osei@…` and `sofia.petrova@…` |
| Oncologist | `amara.okafor@cancerinsight.test` | Looks after the three demo patients below; 11 other oncologists exist |
| Patient | `patient1@cancerinsight.test` | AI processing and research both consented |
| Patient | `patient2@cancerinsight.test` | AI processing **refused**: the oncologist never sees AI results for them |
| Patient | `patient3@cancerinsight.test` | Research **refused**: hidden from every researcher page |

## 4. A walkthrough

**Oncologist** (`amara.okafor@…`)
1. **Dashboard**: patient list, tasks and appointments (add some), report counts, recent activity.
2. **Patients**, then open the first patient: record your own **clinical assessment** first.
   The AI predictions only appear after that, and only for patients who consented to AI processing.
3. **Give feedback on an AI prediction** (rating and comment). The research team sees it.
4. **Reports**: write a draft linked to your assessment and the prediction, then **release** it.
5. Try patient 2 (AI refused): after your assessment, no AI results are shown.
6. **New patient** registers a patient, their diagnosis, treatment and consent.

**Researcher** (`iris.calloway@…`)
1. **Dashboard**: cohort tiles, prediction stages (pending, draft, released), accuracy by cancer
   group, mutations in selected genes, patients table, mutation explorer, and recent oncologist feedback.
2. **Predictions**: filter by stage, cancer type, model and doctor; open one to compare the
   doctor's initial call, the model's call, the final report and the recorded diagnosis, and leave feedback.
3. **Model performance**: confusion matrix, accuracy by model version, calibration, and the
   doctor-vs-model comparison, plus how the model was tested (`ml/model_metrics.json`).
4. **Doctors** and **My feedback**.
5. Patient 3 refused research, so opening `researcher/research-patient.php?id=18` says "not available".

**Patient** (`patient1@…`)
Overview, appointments, records (diagnoses and samples), results (mutations), doctors and settings.

## 5. Automated tests (optional)

From the `biom9450-cancer-portal` folder, with MySQL running and the database loaded:

```
C:\xampp\php\php.exe tests\research-pages-test.php
C:\xampp\php\php.exe tests\patient-pages-test.php
```

- `research-pages-test.php`: 72 checks of the researcher pages and the oncologist workflow
  (every page loads, the figures match the database, access control, bad input, consent rules,
  the feedback forms). Expected result: `72 passed, 0 failed`.
- `patient-pages-test.php`: 23 checks of the patient pages (access control, each page shows the
  signed-in patient's own data and nobody else's, appointment requests, AI settings). It uses two
  temporary patient logins. Expected result: `23 passed, 0 failed`.

Each starts PHP's own server (ports 8765 and 8766) and removes everything it writes.

## 6. Retraining the model (optional, needs Python 3)

`ml/data/TCGA_2000_matched_profiles/` has the two dataset files the mutation model trains on
(`mutation_presence_2000.tsv.gz`, `selected_samples.csv`).

```
pip install pandas numpy scikit-learn matplotlib
cd ml\data\TCGA_2000_matched_profiles
python ..\..\train_mutations.py
```

This prints the test results and writes `model.json` and `model_metrics.json` into that folder.
Copying them over `ml/model.json` and `ml/model_metrics.json` updates the "How the model was
tested" section of Model performance. `ml/README.md` describes the model, its results and its tests.

**Rebuilding the database files themselves** (`database/generated/`) also needs the full dataset
package (`mutations_2000.maf.gz` and `expression_2000.tsv.gz`, about 335 MB, from the course's
TCGA 2,000 matched-profiles download). The steps are in `database/README.md`; the generated files
are already included, so this isn't needed to run the site.

## 7. What is real and what is synthetic

- **From the dataset:** each patient's cancer type, samples, every gene and mutation, allele
  frequencies, the 33 cancer types.
- **From the team's models:** every prediction and probability (each patient predicted by a model
  that did not see them in training).
- **Synthetic** (the dataset has no clinical details or staff): patient names, birthdates and
  diagnosis dates, the staff accounts, which oncologist looks after which patient, and the three
  demo patient logins with their consent choices.
