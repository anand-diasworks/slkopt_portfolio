# Sentiment Analysis FastAPI App: Architecture Diagrams

**Context:** #ScoringModel
**Source:** `03-ScoringModel/SentimentAnalysis/fastapi-model-app/`
**Companion doc:** `Sentiment-Analysis-FastAPI-Code-Analysis.md`

**Legend.** Solid boxes are confirmed from the code. Dashed boxes are unknown or not in the repository.

---

## 1. Known Gaps Affecting the Architecture

| Item | Status | Detail |
|------|--------|--------|
| `model.pkl` | **Known missing** | Not in the repo. Provided by Sleek Options (Vardhan) during KT. The app can't start without it. |
| `uvicorn` | **Unconfirmed** | Not in `requirements.txt`. The `fastapi` package does not install it as a dependency. Only the Docker `CMD` and the Azure startup command (not in the repo) would need it. See section 5. |
| Azure startup command | Unknown | Not in the repo. May be set in the App Service portal. |
| Caller of `/predict` | Unknown | No client or integration code is in the repo. |

---

## 2. System Context

```mermaid
flowchart LR
    CALLER[["Caller (unknown)<br/>Sleek Options platform / alert pipeline?"]]:::unknown
    API["Sentiment Scoring API<br/>FastAPI app<br/>sleekrankingapi-dev"]
    MODEL[("model.pkl<br/>scikit-learn model<br/>NOT IN REPO")]:::unknown

    CALLER -- "POST /predict<br/>JSON, string fields" --> API
    API -- "{prediction: [probability]}" --> CALLER
    API -- "joblib.load at startup" --> MODEL

    classDef unknown stroke-dasharray: 5 5,fill:#fff7e6,stroke:#d48806;
```

---

## 3. Component Architecture

```mermaid
flowchart TB
    subgraph APP["fastapi-model-app (single Python process)"]
        direction TB
        ROUTES["main.py<br/>GET /  |  POST /predict"]
        SCHEMA["schemas.py<br/>RawInput (request)<br/>PredictionInput (9 features)<br/>PredictionOutput (unused)"]
        UTIL["utils.py<br/>transformRawToModelInput()<br/>casts types, derives 4 features"]
        DF["pandas DataFrame<br/>(1 row, 9 columns)"]
        MODELOBJ["Loaded model object<br/>predict_proba()[:, 1]"]
    end

    PKL[("model.pkl")]:::unknown

    ROUTES -- "validate body" --> SCHEMA
    ROUTES -- "RawInput" --> UTIL
    UTIL -- "PredictionInput" --> ROUTES
    ROUTES -- "model_dump()" --> DF
    DF --> MODELOBJ
    PKL -. "joblib.load at import" .-> MODELOBJ
    MODELOBJ -- "probability" --> ROUTES

    classDef unknown stroke-dasharray: 5 5,fill:#fff7e6,stroke:#d48806;
```

### Feature derivation (inside `utils.py`)

```mermaid
flowchart LR
    subgraph IN["Raw inputs used"]
        P[optionPrice]
        O[OTMPercentage]
        D[daysToExpiry]
        V[previousVolume]
        I[previousOI]
    end
    subgraph DER["Derived features"]
        F1["OtmOptionPriceInteraction<br/>= OTM x price"]
        F2["previousVolumePreviousOIInteraction<br/>= volume x OI"]
        F3["OtmDaysToExpiryInteraction<br/>= OTM / (days + 1)"]
        F4["volatilityPriceRatio<br/>= volume / (price + 1e-6)"]
    end
    O --> F1
    P --> F1
    V --> F2
    I --> F2
    O --> F3
    D --> F3
    V --> F4
    P --> F4
    IN --> M["9-feature row to model"]
    DER --> M
```

Unused request fields: `alertId`, `symbol`, `optionSymbol`, `optionType`, `peakProfitPercentage`, `latestProfitPercentage`.

---

## 4. Request Sequence

```mermaid
sequenceDiagram
    participant C as Caller
    participant R as main.py (/predict)
    participant S as RawInput (Pydantic)
    participant U as utils.py
    participant M as model (from model.pkl)

    C->>R: POST /predict
    R->>S: validate
    alt invalid body
        S-->>C: HTTP 422
    end
    R->>U: transformRawToModelInput
    U-->>R: PredictionInput
    R->>M: predict_proba(DataFrame)
    M-->>R: [[p0, p1]]
    R-->>C: HTTP 200 {"prediction": [p1]}
    Note over R,C: Any exception in transform or predict gives HTTP 200 {"prediction": []}
```

---

## 5. Deployment Architecture

### 5.1 Azure App Service path (evidence: `.deployment`, `.vscode/settings.json`)

```mermaid
flowchart LR
    DEV["Developer machine<br/>VS Code + Azure App Service extension"]
    ZIP["Deploy zip<br/>excludes __pycache__, venvs, .env, .vscode"]
    subgraph AZ["Azure subscription"]
        subgraph RG["Resource group: sodev"]
            KUDU["Kudu / SCM<br/>SCM_DO_BUILD_DURING_DEPLOYMENT=true<br/>pip install -r requirements.txt"]
            WEB["Web App: sleekrankingapi-dev<br/>Python runtime"]
            START{{"Startup command<br/>NOT IN REPO"}}:::unknown
        end
    end
    CLIENT[["Caller (unknown)"]]:::unknown

    DEV --> ZIP --> KUDU --> WEB
    START -.-> WEB
    CLIENT -- HTTPS --> WEB

    classDef unknown stroke-dasharray: 5 5,fill:#fff7e6,stroke:#d48806;
```

`model.pkl` goes into the zip only if it is in the folder at deploy time. The Python version used by the Web App is not in the repo. The Dockerfile uses 3.11 and the `__pycache__` files are 3.11.

### 5.2 Docker path (evidence: `Dockerfile`)

```mermaid
flowchart LR
    BASE["python:3.11-slim"] --> WD["WORKDIR /app"]
    WD --> REQ["COPY requirements.txt<br/>pip install"]
    REQ --> SRC["COPY . .<br/>main.py, utils.py, schemas.py, model.pkl"]
    SRC --> RUN["CMD uvicorn main:app<br/>0.0.0.0:8000"]
    RUN --> PORT(["Port 8000"])
    REG[("Image registry / host<br/>NOT IN REPO")]:::unknown
    SRC -.-> REG

    classDef unknown stroke-dasharray: 5 5,fill:#fff7e6,stroke:#d48806;
```

No evidence in the repo that the Docker image is built or deployed anywhere.

---

## 6. The uvicorn Question

`uvicorn` is not listed in `requirements.txt`, and the `fastapi` package (as pinned, not `fastapi[standard]`) does not install it. So whether the app runs depends on how it is started:

| Start method | Needs uvicorn? | Works with current `requirements.txt`? |
|--------------|----------------|----------------------------------------|
| Docker `CMD ["uvicorn", ...]` | Yes | **No**, unless uvicorn is installed elsewhere |
| Azure startup `gunicorn -k uvicorn.workers.UvicornWorker main:app` | Yes (worker class) | **No** |
| Azure startup `python -m uvicorn main:app ...` | Yes | **No** |
| Azure default (no custom command) | n/a | Not a working FastAPI start, since the default expects a WSGI app |

**How to settle it (no code change needed):**
1. In the Azure portal for `sleekrankingapi-dev`, open Configuration, then General settings, and read the Startup Command.
2. Open the Kudu console (`https://sleekrankingapi-dev.scm.azurewebsites.net`) and run `pip list` in the app's virtual environment to see whether `uvicorn` and `gunicorn` are installed.
3. Ask Vardhan how the app was started.

If uvicorn is absent, add it to `requirements.txt` (for example `uvicorn==<version>`) and pin it like the other packages. I have not changed the app code.

---

## 7. Gaps to Close During KT

1. Obtain `model.pkl` plus its training code and the scikit-learn version used to produce it.
2. Confirm the Azure startup command and the uvicorn answer from section 6.
3. Identify the caller of `/predict` and what it does with the probability.
4. Confirm what `label62` means, and whether this service is the alert-scoring model or a separate model (compare `Requirements-Alert-Scoring-and-AI-Confidence.md`).
5. Confirm whether the Docker path is used.
