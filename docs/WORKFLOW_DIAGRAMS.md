# FraudShield AI Enterprise — Working Flow Diagrams

This document provides three end-to-end working flow diagrams detailing how transactions, batch datasets, and machine learning models flow through **FraudShield AI Enterprise**.

---

## 1. Real-Time Single Transaction Scoring & Auto-Case Workflow (`POST /predict`)

This flow covers live transaction evaluation from the React dashboard (`/analyze`) or external REST clients through Pydantic validation, feature engineering, dual ML + Rules scoring, SHAP explainability, composite decisioning, and automatic analyst case creation in SQLite.

```mermaid
flowchart TD
    Start(["Client / React SPA (/analyze)\nPOST /predict"]) --> Validate["Pydantic Transaction Schema (app/main.py)\nValidate numeric >= 0 and type in\n{CASH_IN, CASH_OUT, DEBIT, PAYMENT, TRANSFER}"]
    Validate -->|Invalid Payload| Err422(["HTTP 422 Validation Error"])
    Validate -->|Valid Payload| LoadModel["Load Model Artifact (src/predict.py)\nmodels/fraud_detection_model.joblib"]
    LoadModel -->|Missing Artifact| Err503(["HTTP 503 Model Not Found"])
    LoadModel -->|Loaded| FeatEng["Row-Local Feature Engineering (src/features.py)\nlog_amount, origin_balance_change,\ndestination_balance_change, origin_balance_error,\ndestination_balance_error, amount_to_origin_balance,\nunusually_high_amount (amount >= 100000)"]

    FeatEng --> MLScore["ML Pipeline Inference\npredict_proba -> fraud_probability (0.0-1.0)\nrisk_score (0-100), risk_level (LOW/MEDIUM/HIGH/CRITICAL)"]
    FeatEng --> RulesEval["Hybrid Rules Engine (src/rules_engine.py)\nEvaluate RULE-001 to RULE-004"]
    FeatEng --> Explain["Explainability Engine\nSHAP TreeExplainer / Heuristic Attribution\n(src/shap_explainer.py & src/predict.py)"]

    MLScore --> Composite["Composite Decision Matrix\ncompute_composite_decision()"]
    RulesEval --> Composite

    Composite --> CheckBlock{"BLOCK rule triggered\nOR risk_score >= 85?"}
    CheckBlock -->|Yes| ActBlock["Decision: BLOCK\nrequires_analyst_review = true"]
    CheckBlock -->|No| CheckReview{"MANUAL_REVIEW rule\nOR risk_score >= 60?"}
    CheckReview -->|Yes| ActReview["Decision: MANUAL_REVIEW\nrequires_analyst_review = true"]
    CheckReview -->|No| CheckChallenge{"CHALLENGE rule\nOR risk_score >= 35?"}
    CheckChallenge -->|Yes| ActChallenge["Decision: CHALLENGE\nrequires_stepup_auth = true (2FA / OTP)"]
    CheckChallenge -->|No| ActAllow["Decision: ALLOW\nLow-risk settlement"]

    ActBlock --> AutoCase["Auto-Create Incident Case (src/case_manager.py)\nInsert into data/cases.db as PENDING_REVIEW\nAssign priority (CRITICAL/HIGH) & case_number"]
    ActReview --> AutoCase

    AutoCase --> Response
    ActChallenge --> Response
    ActAllow --> Response
    Explain --> Response

    Response(["JSON Response\nprediction, fraud_probability, risk_score, decision,\ntriggered_rules, shap_explanations, explanation, case_number"])
```

---

## 2. Batch Dataset Upload, Profiling & Report Export Workflow

This flow illustrates how uploaded `.csv` and `.xlsx` transaction files move through schema validation, data quality profiling, batch scoring, analytics aggregation, and formatted CSV/Excel report generation.

```mermaid
flowchart TD
    Upload(["User / React SPA (/upload, /reports)\nUpload .csv or .xlsx File"]) --> FileCheck{"Extension is .csv/.xlsx\nand file is non-empty?"}
    FileCheck -->|No| Err400(["HTTP 400 Bad Request"])
    FileCheck -->|Yes| Parse["Parse with Pandas\nread_csv() or read_excel()"]
    Parse --> Mapping{"Optional column_mapping\nprovided?"}
    Mapping -->|Yes| Rename["Rename mapped columns\nto PaySim schema"]
    Mapping -->|No| ModeSplit
    Rename --> ModeSplit

    ModeSplit{"Requested Endpoint"}

    ModeSplit -->|"POST /upload/validate"| ValCheck["Schema & Quality Audit (src/data_preprocessing.py)\nvalidate_paysim(require_target=False)\nquality_report() & sample 5 rows"]
    ValCheck --> OutVal(["JSON Validation & Profile Response"])

    ModeSplit -->|"POST /predict/batch\nPOST /upload/analyze\nPOST /reports/download-*"| BatchPredict["Batch Inference (src/predict.py: predict_frame)\nengineer_features() -> ML predict_proba()\n-> row-wise evaluate_rules() & composite decision"]

    BatchPredict --> Analytics["Aggregate Batch Analytics (src/analytics.py)\ncompute_dataset_analytics()\n(fraud rate, risk distribution, type breakdown)"]

    Analytics --> OutputRoute{"Output Format"}
    OutputRoute -->|"/predict/batch"| OutPage(["Paginated JSON\npage, page_size, analytics, transactions"])
    OutputRoute -->|"/upload/analyze"| OutTop(["Summary JSON\nprofile, analytics, top 100 by fraud_probability"])
    OutputRoute -->|"/reports/download-csv"| OutCSV(["CSV Download (src/report_generator.py)\ngenerate_csv_report() -> fraudshield_results.csv"])
    OutputRoute -->|"/reports/download-xlsx"| OutXLSX(["Excel Download (src/report_generator.py)\ngenerate_xlsx_report() -> fraudshield_report.xlsx"])
```

---

## 3. Offline ML Model Training, Selection & Evaluation Pipeline

This flow shows the reproducible offline training pipeline (`python -m src.train <dataset_path>`) that prevents test-set leakage, benchmarks four candidate classifiers, selects the winning pipeline, and publishes artifacts consumed by the API and dashboard.

```mermaid
flowchart LR
    DataSrc["Dataset Ingestion (src/train.py)\nCSV or Parquet via load_dataset()\n(e.g. src/generate_demo_data.py)"] --> ValTrain["Validate PaySim Schema\nvalidate_paysim(require_target=True)"]
    ValTrain --> FeatTrain["Feature Engineering\nengineer_features() -> 13 numeric + type"]
    FeatTrain --> Split["Stratified 80/20 Split\ntrain_test_split(stratify=isFraud, random_state=42)"]

    Split --> Preproc["ColumnTransformer Pipeline\nNumeric: Median Imputer + StandardScaler\nCategorical (type): Most-Frequent Imputer + OneHotEncoder"]

    Preproc --> Cand1["Logistic Regression\n(class_weight=balanced)"]
    Preproc --> Cand2["Decision Tree\n(class_weight=balanced)"]
    Preproc --> Cand3["Random Forest\n(200 trees, balanced_subsample)"]
    Preproc --> Cand4["HistGradientBoosting\nClassifier"]

    Cand1 --> Eval["Evaluate on 20% Test Split\nAccuracy, Precision, Recall, F1, ROC-AUC, PR-AUC"]
    Cand2 --> Eval
    Cand3 --> Eval
    Cand4 --> Eval

    Eval --> Select["Select Winning Model\nmax by (PR-AUC, Recall)"]
    Select --> ExportModel["Save Serialized Pipeline\nmodels/fraud_detection_model.joblib"]
    Select --> ExportMetrics["Compute Confusion Matrix, ROC/PR Curves,\nFeature Importances, Type Stats & Daily Trend\n-> reports/model_metrics.json"]

    ExportModel --> APIReady["Served at Runtime by /predict & /health"]
    ExportMetrics --> DashReady["Served to Dashboard via /model-info & /analytics/*"]
```
