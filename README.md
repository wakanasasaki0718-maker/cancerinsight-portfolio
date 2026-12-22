# CancerInsight

CancerInsight is a group-built cancer mutation research portal with patient, oncologist and researcher workflows. This portfolio copy keeps the full application source so that the researcher pages still work with the shared login, database and prediction components.

## My contribution

My part of the project was mainly the **machine learning** and the **data visualisation charts**.

**Machine learning (`ml/`)**
- Training and evaluating the model that predicts cancer type from mutation data (`ml/train.py`, `ml/train_mutations.py`)
- Generating predictions for every patient (`ml/predict_all.py`) and saving the model and its metrics (`ml/model.json`, `ml/model_metrics.json`)
- Connecting the predictions to the portal (`includes/predictor.php`, `includes/research.php`)

**Visualisation and analysis pages (researcher area)**
- A cohort dashboard with the prediction workflow, model accuracy, selected-gene mutation summaries and a mutation explorer
- Prediction detail pages that show model probabilities and the mutation evidence behind them
- A model performance page with confusion matrices, accuracy by cancer type, confidence calibration, doctor-versus-model comparisons and held-out evaluation results

Relevant files: `ml/`, `public/pages/researcher/`, `includes/research.php`, `includes/predictor.php`, `public/pages/js/research-charts.js`, `public/pages/js/research-prediction.js` and `public/pages/js/model-performance.js`.

## Credit to my teammates

The design of the portal and everything else was built by my amazing teammates, including:
- the overall design and styling
- login and account management
- the patient and oncologist workflows (dashboards, appointments, records, reports and feedback)
- the database schema and data setup

They are kept in this copy so the researcher pages run as part of the full application. I am grateful to my teammates for building such a strong foundation.

## Run locally

See [HOW-TO-RUN.md](HOW-TO-RUN.md) for setup instructions.

The generated TCGA SQL and raw training data are excluded from this portfolio copy's Git history because they are large derived data files. To populate a local database, obtain the authorised TCGA 2,000 matched-profiles package and follow [database/README.md](database/README.md) to build the generated SQL files first.

Copy `config/config.example.php` to `config/config.php` and set your local MySQL/MariaDB connection there. `config/config.php` is ignored by Git; never commit local database credentials.

## Note

The model is an educational research prototype, not a clinically validated diagnostic tool. Demo names and clinical details are synthetic.
