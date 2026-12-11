# FraudShield AI Enterprise — Comprehensive Project Report & System Design

**Project Title:** FraudShield AI Enterprise: AI-Powered Financial Risk Intelligence, Hybrid Rules Engine & Case Management Platform  
**Repository / Workspace:** `Fraud Detection System`  
**Version:** 2.0.0  

---

## Table of Contents

1. [List of Figures](#1-list-of-figures)
2. [Abstract](#2-abstract)
3. [Introduction](#3-introduction)
4. [Objectives](#4-objectives)
5. [Project Overview](#5-project-overview)
6. [Benefits](#6-benefits)
7. [Scope of Project](#7-scope-of-project)
8. [Requirement Analysis](#8-requirement-analysis)
   - [8.1 Functional Requirements](#81-functional-requirements)
   - [8.2 Non-Functional Requirements](#82-non-functional-requirements)
   - [8.3 Software & Technology Requirements](#83-software--technology-requirements)
   - [8.4 Hardware & Runtime Environment Requirements](#84-hardware--runtime-environment-requirements)
9. [Project Design Flow](#9-project-design-flow)
   - [9.1 Four-Tier System Architecture](#91-four-tier-system-architecture)
   - [9.2 Data Validation & Feature Engineering Design](#92-data-validation--feature-engineering-design)
   - [9.3 ML Pipeline Training, Benchmarking & Model Selection](#93-ml-pipeline-training-benchmarking--model-selection)
   - [9.4 Hybrid Rules Engine & Composite Decision Matrix](#94-hybrid-rules-engine--composite-decision-matrix)
   - [9.5 Explainable AI (XAI) & Analyst Case Lifecycle](#95-explainable-ai-xai--analyst-case-lifecycle)
   - [9.6 Batch Processing, Reporting & Container Deployment](#96-batch-processing-reporting--container-deployment)
10. [Flow Diagrams](#10-flow-diagrams)
    - [Figure 1: Four-Tier System Architecture & Component Topology](#figure-1-four-tier-system-architecture--component-topology)
    - [Figure 2: Real-Time Transaction Scoring & Auto-Case Workflow](#figure-2-real-time-transaction-scoring--auto-case-workflow)
    - [Figure 3: Hybrid Decision Engine, XAI & Case Lifecycle](#figure-3-hybrid-decision-engine-xai--case-lifecycle)
    - [Figure 4: Batch Dataset Upload, Profiling & Report Export Workflow](#figure-4-batch-dataset-upload-profiling--report-export-workflow)
    - [Figure 5: Offline ML Model Training, Selection & Evaluation Pipeline](#figure-5-offline-ml-model-training-selection--evaluation-pipeline)
    - [Figure 6: ML Lifecycle, QA & Container Deployment Flow](#figure-6-ml-lifecycle-qa--container-deployment-flow)
11. [Conclusion](#11-conclusion)
12. [Future Works](#12-future-works)

---

## 1. List of Figures

| Figure No. | Title | File Reference |
| :--- | :--- | :--- |
| **Figure 1** | Four-Tier System Architecture & Component Topology | [04_project_design_architecture.jpg](diagrams/04_project_design_architecture.jpg) |
| **Figure 2** | Real-Time Transaction Scoring & Auto-Case Workflow (`POST /predict`) | [01_realtime_prediction_flow.jpg](diagrams/01_realtime_prediction_flow.jpg) |
| **Figure 3** | Hybrid Decision Engine, XAI & Analyst Case Lifecycle | [05_project_design_hybrid_decision_xai.jpg](diagrams/05_project_design_hybrid_decision_xai.jpg) |
| **Figure 4** | Batch Dataset Upload, Profiling & Report Export Workflow | [02_batch_upload_report_flow.jpg](diagrams/02_batch_upload_report_flow.jpg) |
| **Figure 5** | Offline ML Model Training, Selection & Evaluation Pipeline | [03_offline_ml_training_pipeline.jpg](diagrams/03_offline_ml_training_pipeline.jpg) |
| **Figure 6** | ML Lifecycle, Automated QA & Container Deployment Flow | [06_project_design_lifecycle_deployment.jpg](diagrams/06_project_design_lifecycle_deployment.jpg) |

---

## 2. Abstract

**FraudShield AI Enterprise** is a full-stack financial fraud detection, risk intelligence, and analyst case management platform designed to detect anomalous PaySim-style monetary transactions across both real-time REST endpoints and high-volume batch uploads. Digital financial ecosystems routinely suffer from severe class imbalance (1.343% fraud prevalence in the 100,000-transaction benchmark dataset), evolving adversarial evasion patterns, and strict compliance demands for transparent automated decisions.

To address these challenges, FraudShield AI combines a leakage-free **scikit-learn** machine learning pipeline (benchmarking Logistic Regression, Decision Tree, Random Forest, and HistGradientBoosting) with a deterministic **Hybrid Rules Engine** (`RULE-001` through `RULE-004`), **SHAP TreeExplainer** feature attributions, and an **SQLite-backed Analyst Case Management** system (`data/cases.db`). Exposed through a **FastAPI** backend (`app/main.py`) with **Pydantic v2** validation and consumed by a 15-route **React 19 + TypeScript + Tailwind CSS** dashboard (`frontend/`), the platform automates transaction triage (`BLOCK`, `MANUAL_REVIEW`, `CHALLENGE`, `ALLOW`), generates multi-sheet OpenPyXL Excel and CSV audit reports, and deploys reproducibly via **Docker** and **Docker Compose**. On the held-out 20,000-row stratified test split, the selected **Random Forest** pipeline achieves **99.38% accuracy**, **0.9905 ROC-AUC**, **0.8107 PR-AUC**, **80.67% recall**, and **74.83% precision**.

---

## 3. Introduction

Electronic payment channels—including wire transfers, cash-outs, and peer-to-peer settlements—require automated risk controls capable of operating accurately within strict latency budgets. Traditional fraud detection systems relying solely on static threshold rules produce excessive false positives and fail to generalize against subtle multi-feature anomalies. Conversely, standalone black-box machine learning models struggle with zero-day policy enforcement and fail to provide compliance officers with auditable explanations.

**FraudShield AI Enterprise** bridges this gap through a **dual-engine hybrid architecture**:
1. **Probabilistic Risk Scoring:** Evaluates 14 transaction features (7 canonical PaySim inputs + 7 row-local engineered features) using a trained Random Forest pipeline serialized in `models/fraud_detection_model.joblib`.
2. **Deterministic Compliance Guardrails:** Evaluates business rules (`RULE-001` to `RULE-004`) in `src/rules_engine.py` and merges rule triggers with ML risk scores via a strict composite hierarchy (`BLOCK > MANUAL_REVIEW > CHALLENGE > ALLOW`).
3. **Explainable AI & Operational Triage:** Generates per-feature SHAP contributions (`src/shap_explainer.py`) alongside heuristic narratives, and automatically opens investigation tickets in `data/cases.db` (`src/case_manager.py`) whenever transactions require analyst sign-off.

---

## 4. Objectives

The primary engineering and operational objectives of the project are:

1. **Eliminate Data Leakage & Train-Serve Skew:** Compute strictly row-local engineered features (`src/features.py`) and bundle preprocessing (`SimpleImputer`, `StandardScaler`, `OneHotEncoder`) inside the serialized `ColumnTransformer` pipeline.
2. **Optimize Imbalanced Fraud Detection:** Evaluate multiple candidate classifiers on a stratified 80/20 split and select the production model by prioritizing **Precision-Recall AUC (PR-AUC)** and **Recall** rather than misleading raw accuracy.
3. **Deliver Hybrid Decision Control:** Fuse ML probabilities with deterministic business rules so high-severity violations (e.g., high-value drains to empty destination accounts) are immediately blocked or escalated.
4. **Provide Transparent Explainability (XAI):** Return ranked SHAP feature contributions and human-readable factor descriptions for every single-transaction prediction.
5. **Enable Closed-Loop Analyst Workflows:** Persist flagged incidents into a SQLite case queue supporting status updates, analyst assignment, investigation notes, and final verdicts.
6. **Support Enterprise Batch Analytics & Reporting:** Validate, profile, score, and export bulk `.csv` and `.xlsx` datasets with pagination, summary KPIs, and multi-sheet Excel workbooks.

---

## 5. Project Overview

FraudShield AI Enterprise is organized into cohesive, decoupled modules spanning backend APIs, ML pipelines, data persistence, frontend visualization, automated tests, and container orchestration:

- **Backend API & Asset Server (`app/main.py`):** FastAPI v2.0.0 application serving REST endpoints for health monitoring, model metadata, single/batch predictions, rules evaluation, dataset validation, analytics curves, case management, and CSV/XLSX downloads, while also serving the compiled React SPA (`frontend/dist`).
- **ML & Risk Intelligence Core (`src/`):**
  - `src/config.py`: Central paths, `RANDOM_STATE = 42`, `MODEL_FEATURES`, `TARGET = "isFraud"`, and `VALID_TYPES`.
  - `src/generate_demo_data.py`: Synthetic 100,000-row PaySim-style dataset generator for reproducible offline demos and training.
  - `src/data_preprocessing.py`: Schema verification (`validate_paysim`) and dataset quality profiling (`quality_report`).
  - `src/features.py`: Row-local feature extraction (`engineer_features`).
  - `src/train.py`: Multi-model training, stratified splitting, evaluation metrics, ROC/PR curve sampling, and artifact publishing.
  - `src/predict.py`: Single (`predict_one`) and batch (`predict_frame`) scoring, risk tiering (`LOW`, `MEDIUM`, `HIGH`, `CRITICAL`), and auto-case creation.
  - `src/rules_engine.py`: Enterprise rule registry (`DEFAULT_RULES`) and `compute_composite_decision()`.
  - `src/shap_explainer.py`: `TreeExplainer` SHAP attribution with OHE type aggregation and heuristic fallback.
  - `src/case_manager.py`: SQLite3 operational case queue (`data/cases.db`) with sample seeding and CRUD helpers.
  - `src/analytics.py` & `src/report_generator.py`: Batch analytics calculations and CSV/OpenPyXL XLSX export generators.
- **Interactive Dashboards:**
  - **React 19 + TypeScript SPA (`frontend/`):** 15 routed pages (`Dashboard`, `AnalyzeTransaction`, `UploadDataset`, `CaseManagement`, `RulesEngine`, `FraudAnalytics`, `TransactionExplorer`, `RiskMonitoring`, `ModelPerformance`, `ExplainableAI`, `Reports`, `SystemHealth`, `ApiDocs`, `Settings`, `About`) powered by Recharts, Lucide icons, Axios, and Tailwind CSS.
  - **Legacy Streamlit Dashboard (`dashboard/app.py`):** Optional secondary visualization container on port `8501`.
- **Verification & Containerization:** Unit and API tests in `tests/` (`test_api.py`, `test_prediction.py`, `test_preprocessing.py`) alongside `Dockerfile` and `docker-compose.yml`.

---

## 6. Benefits

1. **Reduced Fraud Exposure with Controlled False Positives:** Combining Random Forest (0.8107 PR-AUC, 0.9905 ROC-AUC) with deterministic rules catches high-risk drains while keeping false positives low (73 out of 19,731 legitimate test transactions).
2. **Auditability & Regulatory Readiness:** Every flagged decision includes triggered rule metadata, SHAP percentage contributions, and persistent case history in SQLite, plus downloadable multi-sheet Excel reports.
3. **Zero-Day Policy Enforcement:** Compliance teams can enforce immediate deterministic thresholds (`RULE-001`–`RULE-004`) without waiting for model retraining.
4. **Operational Efficiency for Analysts:** Auto-triage assigns `CRITICAL`, `HIGH`, or `MEDIUM` priority tickets directly into the `CaseManagement` workflow, preventing manual spreadsheet tracking.
5. **Rapid Integration & Portability:** OpenAPI/Swagger documentation (`/api/docs`), Pydantic v2 validation, column mapping for custom CSV/XLSX headers, and Docker Compose support enable fast deployment across environments.

---

## 7. Scope of Project

### In-Scope Capabilities
- **Transaction Types Supported:** PaySim financial categories `CASH_IN`, `CASH_OUT`, `DEBIT`, `PAYMENT`, and `TRANSFER`.
- **Scoring Modes:** Real-time single-transaction scoring (`POST /predict`) and asynchronous/paginated batch file scoring (`POST /predict/batch`, `POST /upload/analyze`) for `.csv` and `.xlsx` files.
- **Explainability & Analytics:** Local per-transaction SHAP explanations, global feature importances, confusion matrix, ROC/PR curves, transaction-type breakdown, and daily `step_bucket` fraud trends.
- **Case Operations:** Creation, filtering (`status`, `priority`), assignment, annotation, and resolution (`RESOLVED_LEGITIMATE`, `CONFIRMED_FRAUD`) of flagged cases.
- **Reporting:** Export of scored transaction ledgers and executive summaries in UTF-8 CSV and multi-sheet `.xlsx` formats.

### Out-of-Scope (Current v2.0 Release)
- Live connection to core banking payment switches or Apache Kafka streaming brokers.
- Multi-tenant authentication, SSO/OAuth2, or role-based access control (RBAC) enforcement.
- Automated online/continuous model retraining triggered directly from analyst verdicts without running `src/train.py`.

---

## 8. Requirement Analysis

### 8.1 Functional Requirements

| ID | Requirement | Implementing Module / Endpoint |
| :--- | :--- | :--- |
| **FR-01** | Validate single transaction payloads (non-negative numbers, valid PaySim `type`). | `app/main.py` (`Transaction` Pydantic schema) |
| **FR-02** | Compute row-local engineered features without target or cross-row leakage. | `src/features.py` (`engineer_features`) |
| **FR-03** | Score single and batch transactions with ML probabilities and `0–100` risk scores. | `src/predict.py` (`predict_one`, `predict_frame`) |
| **FR-04** | Evaluate deterministic business rules (`RULE-001`–`RULE-004`) and compute composite decision. | `src/rules_engine.py` (`evaluate_rules`, `compute_composite_decision`) |
| **FR-05** | Generate SHAP and heuristic feature-level explanations per transaction. | `src/shap_explainer.py`, `src/predict.py` |
| **FR-06** | Automatically create SQLite investigation cases for `BLOCK` and `MANUAL_REVIEW` outcomes. | `src/case_manager.py` (`create_case`), `data/cases.db` |
| **FR-07** | Support `.csv` / `.xlsx` upload validation, quality profiling, and custom `column_mapping`. | `app/main.py` (`/upload/validate`, `/upload/analyze`), `src/data_preprocessing.py` |
| **FR-08** | Export scored datasets as CSV and multi-sheet XLSX audit workbooks. | `src/report_generator.py` (`/reports/download-csv`, `/reports/download-xlsx`) |
| **FR-09** | Train, benchmark, and select the best classifier from 4 candidates, publishing metrics. | `src/train.py`, `models/fraud_detection_model.joblib`, `reports/model_metrics.json` |
| **FR-10** | Provide interactive UI views for scoring, cases, rules, XAI, analytics, and system health. | `frontend/src/App.tsx` (15 React routes) |

### 8.2 Non-Functional Requirements

- **Accuracy & Imbalance Resilience:** Model selection maximizes `(PR-AUC, Recall)` to minimize missed fraudulent transactions on skewed datasets.
- **Reliability & Graceful Degradation:** `/health` returns `200 OK` with `"degraded"` status if the model artifact is absent rather than crashing; SHAP falls back to heuristic attribution for non-tree estimators.
- **Reproducibility:** Fixed `RANDOM_STATE = 42` across data generation, stratified train/test splitting, and model training.
- **Maintainability & Modularity:** Clear separation between API routes (`app/`), ML/domain logic (`src/`), frontend (`frontend/`), and tests (`tests/`).
- **Portability:** Containerized execution via `Dockerfile` (`python:3.11-slim`) and `docker-compose.yml`.

### 8.3 Software & Technology Requirements

| Layer | Technologies & Minimum Versions (`requirements.txt` / `package.json`) |
| :--- | :--- |
| **Runtime & Language** | Python 3.11+, Node.js 18+ (for building `frontend/`), TypeScript ~6.0.2 |
| **Backend API** | FastAPI `>=0.115,<1.0`, Uvicorn `>=0.30,<1.0`, Pydantic `>=2.8,<3.0`, python-multipart, aiofiles |
| **ML & Data Science** | scikit-learn `>=1.5,<2.0`, imbalanced-learn `>=0.12,<1.0`, Pandas `>=2.2,<3.0`, NumPy `>=1.26,<3.0`, Joblib `>=1.4,<2.0`, SHAP (optional/runtime XAI) |
| **Reporting & Database** | OpenPyXL `>=3.1,<4.0`, SQLite3 (Python standard library) |
| **Frontend SPA** | React `19.2.8`, React Router `7.18.3`, Tailwind CSS `3.4.19`, Recharts `3.10.1`, Axios `1.20.0`, Lucide React, Vite `8.3.0` |
| **Legacy UI & QA** | Streamlit `>=1.38,<2.0`, Plotly `>=5.24,<7.0`, Pytest `>=8.0,<9.0`, HTTPX `>=0.27,<1.0` |
| **Containerization** | Docker & Docker Compose |

### 8.4 Hardware & Runtime Environment Requirements

- **Development / Inference Minimum:** 2-core CPU, 4 GB RAM, ~1 GB disk space (for dependencies, `fraud_detection_model.joblib`, SQLite DB, and sample datasets).
- **Training Recommended:** 4+ CPU cores (used by `RandomForestClassifier(..., n_jobs=-1)`), 8 GB RAM for 100k+ row datasets.
- **Network Ports:** `8000` (FastAPI REST API + React SPA) and `8501` (optional Streamlit dashboard).

---

## 9. Project Design Flow

### 9.1 Four-Tier System Architecture

The system separates responsibilities into four horizontal tiers (detailed visually in **Figure 1**):
1. **Presentation & Client Layer:** Serves the 15-page React 19 SPA, optional Streamlit UI, and external REST clients via OpenAPI/Swagger (`/api/docs`).
2. **API Gateway & Validation Layer (`app/main.py`):** Enforces CORS policies and Pydantic v2 validation (`Transaction`, `CaseUpdateRequest`), rejecting invalid inputs with `HTTP 422` and missing models with `HTTP 503`.
3. **Core Risk Intelligence Layer (`src/`):** Executes data validation, feature engineering, ML scoring, hybrid rule evaluation, SHAP attribution, analytics aggregation, and report formatting.
4. **Persistence & Artifact Layer:** Stores serialized pipelines (`models/fraud_detection_model.joblib`), evaluation metrics (`reports/model_metrics.json`), and incident tickets (`data/cases.db`).

### 9.2 Data Validation & Feature Engineering Design

Uploaded datasets pass through `validate_paysim()` and `quality_report()` (`src/data_preprocessing.py`) to detect missing columns, negative amounts, invalid transaction types, duplicates, and infinite values. Next, `engineer_features()` (`src/features.py`) generates seven row-local features alongside the seven canonical PaySim inputs (`step`, `type`, `amount`, `oldbalanceOrg`, `newbalanceOrig`, `oldbalanceDest`, `newbalanceDest`):

- `log_amount`: `np.log1p(amount.clip(lower=0))`
- `origin_balance_change`: `oldbalanceOrg - newbalanceOrig`
- `destination_balance_change`: `newbalanceDest - oldbalanceDest`
- `origin_balance_error`: `|oldbalanceOrg - amount - newbalanceOrig|`
- `destination_balance_error`: `|oldbalanceDest + amount - newbalanceDest|`
- `amount_to_origin_balance`: `amount / oldbalanceOrg` (NaN-safe when `oldbalanceOrg == 0`)
- `unusually_high_amount`: `1` if `amount >= 100,000` else `0`

### 9.3 ML Pipeline Training, Benchmarking & Model Selection

`src/train.py` loads CSV or Parquet datasets, validates targets (`isFraud`), performs a stratified 80/20 split (`random_state=42`), and wraps preprocessing inside a `ColumnTransformer` (`SimpleImputer(median) + StandardScaler` for the 13 numeric features; `SimpleImputer(most_frequent) + OneHotEncoder(handle_unknown="ignore")` for `type`). Four candidate models are benchmarked on the 20,000-row held-out test set:

| Model Algorithm | Accuracy | Precision | Recall | F1-Score | ROC-AUC | PR-AUC | Selection |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Random Forest** (`n_estimators=200`, `balanced_subsample`) | **99.38%** | **74.83%** | **80.67%** | **77.64%** | **0.9905** | **0.8107** | **Selected** |
| Logistic Regression (`class_weight=balanced`) | 98.10% | 41.49% | 99.63% | 58.58% | 0.9975 | 0.7986 | Candidate |
| Decision Tree (`min_samples_leaf=10`, `balanced`) | 99.17% | 62.03% | 97.77% | 75.90% | 0.9868 | 0.7879 | Candidate |
| HistGradientBoostingClassifier | 99.37% | 73.99% | 81.41% | 77.52% | 0.9974 | 0.7842 | Candidate |

On the 20,000-row test split, the selected Random Forest achieved **TN = 19,658**, **FP = 73**, **FN = 52**, and **TP = 217**.

### 9.4 Hybrid Rules Engine & Composite Decision Matrix

`src/rules_engine.py` evaluates four deterministic rules against each transaction:
- **`RULE-001` (`CRITICAL` → `BLOCK`):** `TRANSFER` or `CASH_OUT` with `amount >= $50,000` and `newbalanceDest == $0.00`.
- **`RULE-002` (`HIGH` → `MANUAL_REVIEW`):** `oldbalanceOrg > $50,000`, `amount >= 95%` of origin balance, and `newbalanceOrig <= 5%` of origin balance.
- **`RULE-003` (`MEDIUM` → `CHALLENGE`):** Single transaction with `amount >= $300,000`.
- **`RULE-004` (`HIGH` → `MANUAL_REVIEW`):** Origin or destination balance reconciliation error `> $10,000`.

`compute_composite_decision()` enforces strict precedence (`BLOCK > MANUAL_REVIEW > CHALLENGE > ALLOW`):
- **`BLOCK`**: Any `BLOCK` rule triggered OR `risk_score >= 85` (`requires_analyst_review = True`).
- **`MANUAL_REVIEW`**: Any `MANUAL_REVIEW` rule triggered OR `risk_score >= 60` (`requires_analyst_review = True`).
- **`CHALLENGE`**: Any `CHALLENGE` rule triggered OR `risk_score >= 35` (`requires_stepup_auth = True`).
- **`ALLOW`**: Otherwise.

### 9.5 Explainable AI (XAI) & Analyst Case Lifecycle

`compute_shap_explanations()` (`src/shap_explainer.py`) applies `shap.TreeExplainer` to the transformed feature vector, sums One-Hot Encoded `type` contributions back to the `type` feature, and sorts normalized percentage contributions (`INCREASES_RISK`, `DECREASES_RISK`, `NEUTRAL`). Whenever `requires_analyst_review` is `True`, `src/predict.py` automatically creates a `PENDING_REVIEW` case in `data/cases.db`, where analysts transition tickets via `PATCH /cases/{case_number}` through `UNDER_INVESTIGATION` to `RESOLVED_LEGITIMATE` or `CONFIRMED_FRAUD`.

### 9.6 Batch Processing, Reporting & Container Deployment

Batch endpoints (`/upload/validate`, `/upload/analyze`, `/predict/batch`, `/reports/download-csv`, `/reports/download-xlsx`) support custom `column_mapping`, paginate scored frames, compute dataset analytics (`src/analytics.py`), and generate downloadable CSVs or 4-sheet OpenPyXL Excel workbooks (`Predictions`, `High Risk`, `Summary`, `By Type`). Automated tests (`tests/test_api.py`, `tests/test_prediction.py`, `tests/test_preprocessing.py`) validate API responses, thresholds, and preprocessing checks prior to Docker Compose deployment.

---

## 10. Flow Diagrams

### Figure 1: Four-Tier System Architecture & Component Topology

![Figure 1: Four-Tier System Architecture & Component Topology](diagrams/04_project_design_architecture.jpg)

---

### Figure 2: Real-Time Transaction Scoring & Auto-Case Workflow

![Figure 2: Real-Time Transaction Scoring & Auto-Case Workflow](diagrams/01_realtime_prediction_flow.jpg)

```mermaid
sequenceDiagram
    autonumber
    actor Client as React SPA / API Consumer
    participant API as FastAPI (app/main.py)
    participant Feat as Feature Extractor (src/features.py)
    participant ML as ML Pipeline (src/predict.py)
    participant Rules as Rules Engine (src/rules_engine.py)
    participant DB as SQLite DB (data/cases.db)

    Client->>API: POST /predict (Transaction JSON)
    API->>API: Pydantic Schema & Type Validation
    API->>Feat: engineer_features()
    par Dual Scoring & XAI
        Feat->>ML: predict_proba() + SHAP TreeExplainer
    and
        Feat->>Rules: Evaluate RULE-001 to RULE-004
    end
    API->>API: compute_composite_decision()
    opt BLOCK or MANUAL_REVIEW
        API->>DB: create_case() -> PENDING_REVIEW
    end
    API-->>Client: Risk Score, Decision, Triggered Rules, SHAP Factors, Case Number
```

---

### Figure 3: Hybrid Decision Engine, XAI & Case Lifecycle

![Figure 3: Hybrid Decision Engine, XAI & Case Lifecycle](diagrams/05_project_design_hybrid_decision_xai.jpg)

```mermaid
stateDiagram-v2
    [*] --> PENDING_REVIEW: Auto-created on BLOCK or MANUAL_REVIEW
    PENDING_REVIEW --> UNDER_INVESTIGATION: Analyst Assigned (PATCH /cases/{id})
    UNDER_INVESTIGATION --> RESOLVED_LEGITIMATE: Verdict = CONFIRMED_LEGITIMATE
    UNDER_INVESTIGATION --> CONFIRMED_FRAUD: Verdict = CONFIRMED_FRAUD
    RESOLVED_LEGITIMATE --> [*]
    CONFIRMED_FRAUD --> [*]
```

---

### Figure 4: Batch Dataset Upload, Profiling & Report Export Workflow

![Figure 4: Batch Dataset Upload, Profiling & Report Export Workflow](diagrams/02_batch_upload_report_flow.jpg)

---

### Figure 5: Offline ML Model Training, Selection & Evaluation Pipeline

![Figure 5: Offline ML Model Training, Selection & Evaluation Pipeline](diagrams/03_offline_ml_training_pipeline.jpg)

---

### Figure 6: ML Lifecycle, QA & Container Deployment Flow

![Figure 6: ML Lifecycle, QA & Container Deployment Flow](diagrams/06_project_design_lifecycle_deployment.jpg)

---

## 11. Conclusion

**FraudShield AI Enterprise** demonstrates a cohesive, production-aligned architecture for modern financial risk intelligence. By pairing a leakage-free **Random Forest** classification pipeline (0.8107 PR-AUC, 0.9905 ROC-AUC) with deterministic **Hybrid Business Rules**, **SHAP Explainable AI**, and an **SQLite-backed Analyst Case Management** workflow, the system resolves the core trade-offs between predictive sensitivity, regulatory explainability, and operational actionability. Combined with bulk dataset profiling, multi-sheet Excel audit reporting, automated Pytest verification, and Docker Compose containerization, the platform provides a robust foundation for both real-time fraud prevention and retrospective compliance auditing.

---

## 12. Future Works

1. **Real-Time Streaming Ingestion (v3.0):** Integrate **Apache Kafka** or **AWS Kinesis** event consumers with an in-memory/Redis feature store to compute stateful velocity and sliding-window behavioral features (e.g., transaction frequency per origin account over 1-hour/24-hour windows).
2. **Probability Calibration:** Apply **Platt Scaling** or **Isotonic Regression** on raw classifier outputs so `fraud_probability` aligns directly with calibrated expected monetary loss for cost-sensitive decision thresholds.
3. **Authentication & Role-Based Access Control (RBAC):** Add **OAuth2 / OIDC JWT** authentication to enforce role separation across compliance analysts, senior fraud officers, and ML administrators.
4. **Database-Backed Dynamic Rules Authoring:** Persist custom business rules in SQLite/PostgreSQL with hot-reload editing from the React `RulesEngine` UI and rule-level audit versioning.
5. **Automated Drift Monitoring & Feedback Retraining:** Periodically feed confirmed analyst verdicts (`CONFIRMED_FRAUD` / `CONFIRMED_LEGITIMATE`) back into scheduled retraining pipelines with population stability index (PSI) drift alerts.
