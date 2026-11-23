# Sentiment Analysis FastAPI App: Local Deployment Architecture

**Context:** #ScoringModel
**Source:** `03-ScoringModel/SentimentAnalysis/fastapi-model-app/`
**Companion docs:** `Sentiment-Analysis-FastAPI-Code-Analysis.md`, `Sentiment-Analysis-Architecture-Diagram.md`

This document describes how to run the service on a developer machine (Windows, PowerShell). It is derived from the code and has not been executed, because `model.pkl` is not in the repo.

**Legend.** Dashed boxes are items not in the repository.

---

## 1. Prerequisites

| Item | Requirement | Source |
|------|-------------|--------|
| Python | 3.11 | `Dockerfile` base image and `__pycache__` (`cpython-311`) |
| `model.pkl` | Placed in the app folder, next to `main.py` | `joblib.load('model.pkl')` uses a path relative to the working directory |
| Dependencies | `requirements.txt` plus `uvicorn` | `uvicorn` is not in `requirements.txt` (see the uvicorn note below) |
| Docker Desktop | Only for Option B | `Dockerfile` |

`model.pkl` must have been created with scikit-learn 1.6.1 (the pinned version). A different version can fail to load or change results.

---

## 2. Local Architecture

### Option A: Python virtual environment (uvicorn directly)

```mermaid
flowchart LR
    subgraph HOST["Developer machine (Windows)"]
        subgraph FOLDER["fastapi-model-app/ (working directory)"]
            PY["main.py, schemas.py, utils.py"]
            PKL[("model.pkl<br/>NOT IN REPO")]:::unknown
        end
        subgraph VENV[".venv (Python 3.11)"]
            DEPS["fastapi, pydantic, pandas, numpy,<br/>scikit-learn 1.6.1, joblib, scipy"]
            UV["uvicorn<br/>(add manually)"]:::unknown
        end
        PROC["Process: uvicorn main:app<br/>127.0.0.1:8000"]
        TOOLS["Test tools<br/>Browser /docs, curl, Postman"]
    end

    FOLDER --> PROC
    VENV --> PROC
    PKL -. "loaded at startup" .-> PROC
    TOOLS -- "HTTP localhost:8000" --> PROC

    classDef unknown stroke-dasharray: 5 5,fill:#fff7e6,stroke:#d48806;
```

### Option B: Docker container

```mermaid
flowchart LR
    subgraph HOST["Developer machine (Windows)"]
        DD["Docker Desktop"]
        subgraph BUILD["docker build"]
            IMG["Image: python:3.11-slim<br/>/app: code + model.pkl<br/>pip install -r requirements.txt"]
        end
        subgraph RUN["docker run -p 8000:8000"]
            CTR["Container<br/>uvicorn main:app 0.0.0.0:8000"]
        end
        TOOLS["Test tools<br/>Browser /docs, curl, Postman"]
    end
    PKL[("model.pkl in build context<br/>NOT IN REPO")]:::unknown

    PKL -.-> BUILD
    DD --> BUILD --> RUN
    TOOLS -- "HTTP localhost:8000" --> CTR

    classDef unknown stroke-dasharray: 5 5,fill:#fff7e6,stroke:#d48806;
```

Option B depends on uvicorn being installed in the image, which `requirements.txt` does not currently guarantee.

---

## 3. Option A: Steps

Run from `03-ScoringModel/SentimentAnalysis/fastapi-model-app`.

```powershell
# 1. Create and activate a virtual environment (Python 3.11)
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1

# 2. Install pinned dependencies
pip install -r requirements.txt

# 3. Install uvicorn (not in requirements.txt)
pip install uvicorn

# 4. Place model.pkl in this folder (next to main.py), then start the app
uvicorn main:app --host 127.0.0.1 --port 8000 --reload
```

Notes:
- The app must start from this folder, because `model.pkl` is loaded by relative path and `main.py` imports `schemas` and `utils` as top-level modules.
- Drop `--reload` for a stable run. With `--reload`, the model reloads on each code change.
- Add `.venv` to `.gitignore` if it is not already ignored.
- On start-up, the app prints the `model.pkl` size in bytes. This confirms the file was found.

### Option B: Steps

```powershell
# From the fastapi-model-app folder, with model.pkl present
docker build -t sentiment-api:local .
docker run --rm -p 8000:8000 sentiment-api:local
```

If the container exits with "uvicorn: executable file not found", add `uvicorn` to `requirements.txt` and rebuild.

---

## 4. Local Verification

### 4.1 Health check

```powershell
curl http://localhost:8000/
# Expected: {"message":"FastAPI app is running!"}
```

Swagger UI is also available at `http://localhost:8000/docs`, since FastAPI enables it by default.

### 4.2 Prediction request

All values are strings, as `RawInput` requires. The values below are illustrative only.

```powershell
$body = @{
  alertId                = "TEST-001"
  symbol                 = "AAPL"
  optionSymbol           = "AAPL260116C00200000"
  optionPrice            = "1.25"
  optionType             = "CALL"
  OTMPercentage          = "3.5"
  daysToExpiry           = "14"
  peakProfitPercentage   = "0"
  latestProfitPercentage = "0"
  previousVolume         = "1200"
  previousOI             = "5400"
} | ConvertTo-Json

Invoke-RestMethod -Uri http://localhost:8000/predict -Method Post -ContentType "application/json" -Body $body
# Expected shape: prediction = [ <float between 0 and 1> ]
```

### 4.3 Expected behaviours

| Case | Result |
|------|--------|
| Valid request | HTTP 200, `{"prediction": [p]}` |
| Missing field, or a JSON number instead of a string | HTTP 422 |
| Non-numeric string (e.g. `"abc"`), or `"14.0"` for `daysToExpiry` | HTTP 200, `{"prediction": []}`, error printed in the console |
| `daysToExpiry = "-1"` | HTTP 200, `{"prediction": []}` (divide by zero) |
| `model.pkl` missing | App fails at startup with `FileNotFoundError` |

---

## 5. Local Port and Process Summary

| Item | Value |
|------|-------|
| Host / port | `127.0.0.1:8000` (Option A), `localhost:8000` mapped to the container (Option B) |
| Endpoints | `GET /`, `POST /predict`, `GET /docs` |
| Process model | One uvicorn process, one model copy in memory |
| State | None. No database, queue, or external service is called |
| Configuration | None. No environment variables are read by the code |

The service has no outbound dependencies, so no network access beyond `pip install` is needed to run it locally.

---

## 6. Open Items

1. Obtain `model.pkl` and the scikit-learn version it was trained with.
2. Decide whether to add `uvicorn` to `requirements.txt` (pinned), after the Azure check described in `Sentiment-Analysis-Architecture-Diagram.md`, section 6.
3. Run the steps above once `model.pkl` is available and update this document with the observed results.
