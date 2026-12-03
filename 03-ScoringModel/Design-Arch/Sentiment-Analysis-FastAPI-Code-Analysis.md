# Sentiment Analysis FastAPI App: Code Analysis

**Context:** #ScoringModel
**Source:** `03-ScoringModel/SentimentAnalysis/fastapi-model-app/`
**Basis:** Direct reading of the code in that folder. Items I could not confirm from the code are marked as such.

---

## 1. Repository Overview

### 1.1 Purpose

A small FastAPI service that takes the raw fields of an option alert, derives four extra features, and returns a probability from a pre-trained scikit-learn model loaded from `model.pkl`. The code calls the result a "Sentiment Score". The model's training target is named `label62` in `schemas.py` (`PredictionOutput`). The code does not say what label 62 means.

### 1.2 Files

| File | Role |
|------|------|
| `main.py` | FastAPI app. Loads `model.pkl` at import time, exposes `GET /` and `POST /predict`. |
| `schemas.py` | Pydantic models: `RawInput` (API request), `PredictionInput` (model features), `PredictionOutput` (declared, unused). |
| `utils.py` | `transformRawToModelInput()`: type conversion and feature engineering. |
| `requirements.txt` | Pinned dependencies. |
| `Dockerfile` | `python:3.11-slim` image, runs `uvicorn main:app` on port 8000. |
| `.deployment` | Azure App Service (Kudu) setting `SCM_DO_BUILD_DURING_DEPLOYMENT=true`. |
| `.vscode/settings.json` | Azure App Service extension deploy settings (target app, zip ignore list). |
| `folder.txt`, `foldercontent.txt` | Empty and a directory listing. No function. |
| `__pycache__/` | Compiled bytecode (Python 3.11). Excluded from Azure deploy zips. |

**`model.pkl` is not in the folder.** `main.py` and the Dockerfile both depend on it being in the app root. The model file, its training code, and its version are not part of this repository.

### 1.3 Stack

- Python 3.11, FastAPI 0.115.13, Pydantic 2.11.7, Starlette 0.46.2
- scikit-learn 1.6.1, joblib 1.5.1, pandas 2.3.0, numpy 2.3.1, scipy 1.15.3
- `uvicorn` is **not** in `requirements.txt` (see section 4).

### 1.4 API Contract

**`GET /`** returns `{"message": "FastAPI app is running!"}`. Used as a health check.

**`POST /predict`** request body (`RawInput`). Every field is a string:

| Field | Used by model | Notes |
|-------|---------------|-------|
| `alertId` | No | Accepted, never used or returned |
| `symbol` | No | Not used |
| `optionSymbol` | No | Not used |
| `optionPrice` | Yes | `float()` |
| `optionType` | No | Not used |
| `OTMPercentage` | Yes | `float()` |
| `daysToExpiry` | Yes | `int()` |
| `peakProfitPercentage` | No | Not used |
| `latestProfitPercentage` | No | Not used |
| `previousVolume` | Yes | `float()` |
| `previousOI` | Yes | `float()` |

Response: `{"prediction": [<float>]}`, the class-1 probability for the single input row. On any error: `{"prediction": []}` with HTTP 200.

### 1.5 Model Features (9, in this order)

| # | Feature | Formula |
|---|---------|---------|
| 1 | `optionPrice` | raw |
| 2 | `OTMPercentage` | raw |
| 3 | `daysToExpiry` | raw (int) |
| 4 | `previousVolume` | raw |
| 5 | `previousOI` | raw |
| 6 | `OtmOptionPriceInteraction` | `OTMPercentage * optionPrice` |
| 7 | `previousVolumePreviousOIInteraction` | `previousVolume * previousOI` |
| 8 | `OtmDaysToExpiryInteraction` | `OTMPercentage / (daysToExpiry + 1)` |
| 9 | `volatilityPriceRatio` | `previousVolume / (optionPrice + 1e-6)` |

The model receives a one-row DataFrame built from `PredictionInput.model_dump()`. Column names and order must match what the model was trained with. This is not verifiable from the repository.

---

## 2. Runtime Flow

```mermaid
sequenceDiagram
    participant C as Client
    participant A as FastAPI (main.py)
    participant S as schemas.RawInput
    participant U as utils.transformRawToModelInput
    participant M as model.pkl (sklearn)

    Note over A,M: Process start
    A->>M: joblib.load('model.pkl')
    A->>A: print(file size of model.pkl)

    C->>A: POST /predict (JSON, all string values)
    A->>S: Validate body (422 if a field is missing or not a string)
    A->>U: transformRawToModelInput(input)
    U->>U: Cast to float/int, compute 4 derived features
    U-->>A: PredictionInput (9 features)
    A->>A: pd.DataFrame([model_dump()])
    A->>M: predict(features)
    A->>M: predict_proba(features)[:, 1]
    M-->>A: probability
    A-->>C: {"prediction": [p]}

    Note over A,C: Any exception: logged with print, response is {"prediction": []} at HTTP 200
```

### 2.1 Steps

1. **Startup.** `model = joblib.load('model.pkl')` runs at import. The path is relative to the process working directory. If the file is missing or was pickled with an incompatible scikit-learn version, the app fails to start. It then prints the file size.
2. **Request validation.** FastAPI validates the body against `RawInput`. A missing field or a non-string value returns HTTP 422 before `predict()` runs. JSON numbers are rejected because every field is typed `str`.
3. **Transformation.** `utils.py` casts strings to numbers and computes the derived features. A bad value (for example `"abc"`, or `"5.0"` for `daysToExpiry`) raises `ValueError`.
4. **Inference.** `model.predict()` is called, but its result is discarded. `predict_proba()[:, 1]` is returned as a list. Only the positive-class probability is exposed.
5. **Error handling.** Two nested `try/except` blocks print the error and fall through to `return {"prediction": []}`. The client sees HTTP 200 and cannot tell a failure from a valid response.

### 2.2 Runtime Characteristics

- Synchronous endpoint (`def`, not `async def`). FastAPI runs it in a thread pool.
- Stateless. One model instance per process, loaded once.
- Single-row inference only. No batch endpoint.
- No authentication, rate limiting, or request logging beyond `print`.

---

## 3. Deployment Flow

Two deployment paths are present. They are not wired together.

### 3.1 Path A: Azure App Service (zip / Kudu build)

Evidence: `.deployment`, `.vscode/settings.json`.

```mermaid
flowchart LR
    A[VS Code<br/>Azure App Service extension] -->|Deploy, subpath '.'| B[Zip of folder<br/>minus zipIgnorePattern]
    B --> C[Kudu / SCM on App Service]
    C -->|SCM_DO_BUILD_DURING_DEPLOYMENT=true| D[pip install -r requirements.txt]
    D --> E[App starts on<br/>sleekrankingapi-dev]
```

- Target (from `settings.json`): Web App `sleekrankingapi-dev`, resource group `sodev`, `Microsoft.Web/sites`. Subscription ID is in the file and not repeated here.
- The zip excludes `__pycache__`, virtual environments, `.env`, and `.vscode`. `model.pkl` is **not** excluded, so it ships in the zip if it sits in the folder at deploy time.
- `SCM_DO_BUILD_DURING_DEPLOYMENT=true` makes Kudu run `pip install -r requirements.txt` on the server.
- **No startup command is in the repo.** No `startup.sh`, no `gunicorn` entry, no config for Azure's startup command. The start command is therefore either set in the App Service portal (Configuration, Startup Command) or Azure's default is used. I could not confirm which from the code. A FastAPI app generally needs an explicit command such as `gunicorn -k uvicorn.workers.UvicornWorker main:app` or `uvicorn main:app --host 0.0.0.0 --port 8000`.

### 3.2 Path B: Docker

Evidence: `Dockerfile`.

```mermaid
flowchart LR
    A[python:3.11-slim] --> B[WORKDIR /app]
    B --> C[COPY requirements.txt]
    C --> D[pip install --no-cache-dir -r requirements.txt]
    D --> E[COPY . .<br/>includes model.pkl]
    E --> F[EXPOSE 8000]
    F --> G["CMD uvicorn main:app<br/>--host 0.0.0.0 --port 8000"]
```

- Dependencies are installed before the source copy, so the pip layer is cached between code-only changes.
- `model.pkl` is baked into the image by `COPY . .`. Changing the model means rebuilding the image.
- There is no `.dockerignore`, so `__pycache__`, `.vscode`, and the txt files are copied in.
- The image runs as root, has no `HEALTHCHECK`, and has no registry or CI/CD definition in the repo. Nothing shows whether this image has been used anywhere.

---

## 4. Findings and Risks

| # | Finding | Impact | Suggested action |
|---|---------|--------|------------------|
| 1 | `model.pkl` is not in the repo | The app cannot start from a clean checkout. Model lineage and version are unknown. | Obtain it from Vardhan. Record the training code, features, and sklearn version. Also confirm what `label62` is. |
| 2 | `uvicorn` is missing from `requirements.txt` | The Docker `CMD` fails at runtime with "uvicorn not found" unless it is installed another way. | Add `uvicorn` (or `uvicorn[standard]`) and pin it. |
| 3 | No startup command for Azure | App Service may not start the app correctly. | Add a startup command and document it. |
| 4 | Errors return HTTP 200 with `{"prediction": []}` | Callers cannot distinguish a failure from "no result". Failures go unnoticed. | Return 422 for bad input and 500 for model errors. |
| 5 | `print()` is the only logging | Little visibility in production. | Use `logging` and include `alertId` in log lines. |
| 6 | Model pickle is coupled to the pinned versions (scikit-learn 1.6.1, numpy 2.3.1) | An unpinned or different version can break loading or change results. | Keep the pins. Verify they match the training environment. |
| 7 | Division edge case: `daysToExpiry == -1` | `ZeroDivisionError`, which is swallowed into an empty response. | Validate that `daysToExpiry >= 0`. |
| 8 | All request fields are strings | Clients must stringify numbers. `"5.0"` fails for `daysToExpiry`. | Type the fields (`float`, `int`) or parse leniently. |
| 9 | Eight `RawInput` fields are unused, and `alertId` is not echoed back | Responses cannot be matched to alerts when called concurrently. | Return `alertId` in the response. |
| 10 | `model.predict()` result is computed and discarded. `PredictionOutput`, the `numpy` import, and `ValidationError` are unused. The `os.path.getsize` debug print remains | Dead code and a wasted call. | Clean up. |
| 11 | No authentication on `/predict` | Anyone who can reach the endpoint can call it. | Confirm the App Service access restrictions or add an API key. |
| 12 | Docker image runs as root, with no `.dockerignore` | Larger image, weaker hardening. | Add a non-root user and a `.dockerignore`. |
| 13 | Naming: "Sentiment Score", folder `SentimentAnalysis`, API app named `sleekrankingapi-dev` | Terminology differs from the "Alert scoring / profit-bucket score" in the existing requirements doc. | Confirm with the client whether this service is the alert-scoring model or a separate model. |

---

## 5. Open Questions for KT

1. What is `label62`, and what is the model's target (what does probability of class 1 represent)?
2. Which algorithm and training data produced `model.pkl`, and where is the training code?
3. Is the model's output a binary probability, or does it relate to the 0 to 5 profit-bucket score and the Red/Orange/Green indicator described in `Requirements-Alert-Scoring-and-AI-Confidence.md`?
4. What is the Azure startup command on `sleekrankingapi-dev`, and is there a production app besides `dev`?
5. Which system calls `/predict` today, and with what payload?
6. Is the Docker path used at all, or only the Azure zip deploy?
