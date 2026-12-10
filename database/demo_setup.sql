-- =====================================================================
-- demo_setup.sql: the last step of a fresh install (see HOW-TO-RUN.md)
-- =====================================================================
-- Run once, after:
--   1. database/schema.sql
--   2. database/generated/01_tcga_data.sql
--   3. database/generated/02_predictions.sql
--   4. database/migrations/002_assessments_and_reports.sql
--
-- What it adds, and why:
--   A. Two tables the oncologist dashboard reads and writes (tasks, appointments).
--      Their columns are the ones public/pages/oncologist/oncologist-dashboard.php and
--      dashboard-actions.php use.
--   B. cancer_types.cancer_code, which the oncologist patient record and report editor
--      select. In this dataset the TCGA code is already the cancer name (BRCA, LUAD ...),
--      so the code is copied from it; nothing is invented.
--   C. Each patient's care team: the oncologist who ran that patient's predictions in
--      02_predictions.sql is recorded as their active oncologist.
--   D. Three DEMO patient logins and their consent records, so the patient pages can be
--      opened and the consent rules can be seen working. These are demo accounts, not
--      data from the dataset.
--
-- Nothing else is added: tasks, appointments, assessments, reports and feedback start
-- empty and are created through the website.
-- =====================================================================

USE cancerinsight;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- A. Oncologist dashboard: tasks and appointments
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS oncologist_tasks (
    task_id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id           INT UNSIGNED NOT NULL,
    patient_id        INT UNSIGNED NULL,
    task_title        VARCHAR(255) NOT NULL,
    task_description  TEXT NULL,
    due_date          DATETIME NULL,
    task_status       ENUM('pending', 'completed') NOT NULL DEFAULT 'pending',
    created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_tasks_user (user_id),
    CONSTRAINT fk_tasks_user
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_tasks_patient
        FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS oncologist_appointments (
    appointment_id        INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id               INT UNSIGNED NOT NULL,
    patient_id            INT UNSIGNED NULL,
    appointment_title     VARCHAR(255) NOT NULL,
    appointment_datetime  DATETIME NOT NULL,
    location              VARCHAR(255) NULL,
    appointment_notes     TEXT NULL,
    appointment_status    ENUM('scheduled', 'completed', 'cancelled') NOT NULL DEFAULT 'scheduled',
    created_at            TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_oappt_user_time (user_id, appointment_datetime),
    CONSTRAINT fk_oappt_user
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_oappt_patient
        FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- B. Cancer type codes (TCGA code = cancer_name in this dataset)
-- ---------------------------------------------------------------------
ALTER TABLE cancer_types ADD COLUMN cancer_code VARCHAR(20) NULL AFTER cancer_name;
UPDATE cancer_types SET cancer_code = cancer_name;

-- ---------------------------------------------------------------------
-- C. Care teams: the oncologist who ran a patient's predictions looks after them
-- ---------------------------------------------------------------------
INSERT IGNORE INTO oncologist_patients (user_id, patient_id, assignment_status)
SELECT DISTINCT p.user_id, p.patient_id, 'active'
FROM predictions p
JOIN professionals pr ON pr.user_id = p.user_id AND pr.professional_type = 'oncologist'
WHERE p.patient_id IS NOT NULL;

-- ---------------------------------------------------------------------
-- D. Demo patient logins (password CancerInsight1!, same as the staff accounts)
--    The first three patients looked after by Dr Amara Okafor, so the same patients can be
--    followed from the oncologist side and the patient side.
--      patient1: AI processing granted, research granted   (full workflow)
--      patient2: AI processing denied,  research granted   (AI results stay hidden)
--      patient3: AI processing granted, research denied    (hidden from researchers)
-- ---------------------------------------------------------------------
SET @amara := (SELECT user_id FROM users WHERE email = 'amara.okafor@cancerinsight.test');
SET @hash  := '$2y$10$WxRsdqKMN6s0oUE1dqWj/eOZzZpTAwFkm4AW34GOEFtaUJcABRTde';

SET @p1 := (SELECT patient_id FROM oncologist_patients WHERE user_id = @amara ORDER BY patient_id LIMIT 1 OFFSET 0);
SET @p2 := (SELECT patient_id FROM oncologist_patients WHERE user_id = @amara ORDER BY patient_id LIMIT 1 OFFSET 1);
SET @p3 := (SELECT patient_id FROM oncologist_patients WHERE user_id = @amara ORDER BY patient_id LIMIT 1 OFFSET 2);

INSERT INTO users (username, email, password_hash, role)
VALUES ('demo_patient1', 'patient1@cancerinsight.test', @hash, 'patient');
UPDATE patients SET user_id = LAST_INSERT_ID(), ai_consent = 1 WHERE patient_id = @p1;

INSERT INTO users (username, email, password_hash, role)
VALUES ('demo_patient2', 'patient2@cancerinsight.test', @hash, 'patient');
UPDATE patients SET user_id = LAST_INSERT_ID(), ai_consent = 0 WHERE patient_id = @p2;

INSERT INTO users (username, email, password_hash, role)
VALUES ('demo_patient3', 'patient3@cancerinsight.test', @hash, 'patient');
UPDATE patients SET user_id = LAST_INSERT_ID(), ai_consent = 1 WHERE patient_id = @p3;

INSERT INTO patient_consents (patient_id, consent_type, consent_status, recorded_by) VALUES
    (@p1, 'ai_processing', 'granted', @amara),
    (@p1, 'research',      'granted', @amara),
    (@p2, 'ai_processing', 'denied',  @amara),
    (@p2, 'research',      'granted', @amara),
    (@p3, 'ai_processing', 'granted', @amara),
    (@p3, 'research',      'denied',  @amara);

-- Summary (shown when run from the command line)
SELECT u.email AS demo_login, p.patient_id, CONCAT(p.first_name, ' ', p.last_name) AS patient
FROM users u JOIN patients p ON p.user_id = u.user_id
WHERE u.role = 'patient'
ORDER BY u.email;
