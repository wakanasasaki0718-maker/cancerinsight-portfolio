# CancerInsight

CancerInsight is a group-built cancer mutation research portal with patient, oncologist, and researcher workflows. This portfolio copy keeps the full application source so the researcher pages retain their shared login, database, and prediction components.

## My contribution

My work focused on integrating mutation and machine-learning data into the researcher experience, especially the data visualizations and analysis pages. The wider portal was developed as a group project.

The researcher area includes:

- A cohort dashboard with prediction workflow, model accuracy, selected-gene mutation summaries, and a mutation explorer.
- Prediction detail pages that show model probabilities and mutation evidence.
- A model performance page with confusion matrices, cancer-type accuracy, confidence calibration, doctor-versus-model comparisons, and held-out model evaluation results.

Relevant files include `public/pages/researcher/`, `includes/research.php`, `includes/predictor.php`, `ml/model_metrics.json`, and `public/pages/js/`.

## Run locally

See [HOW-TO-RUN.md](HOW-TO-RUN.md) for setup instructions. The generated TCGA SQL and raw training data are excluded from this portfolio copy's Git history because they are large derived/data files. To populate a local database, obtain the authorized TCGA 2,000 matched-profiles package and follow [database/README.md](database/README.md) to build the generated SQL files first.

Copy `config/config.example.php` to `config/config.php` and set your local MySQL/MariaDB connection there. `config/config.php` is ignored by Git; never commit local database credentials.

The model is an educational research prototype, not a clinically validated diagnostic tool. Demo names and clinical details are synthetic.
