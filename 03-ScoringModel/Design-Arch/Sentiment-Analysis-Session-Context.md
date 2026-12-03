# Sentiment Analysis FastAPI App: Session Context

**Context:** #ScoringModel
**Purpose:** Hand-off notes so work can resume in a new session or after the code moves out of the workspace. Last updated: 20 Nov 2026.

---

## 1. Objectives

Work on the Sentiment Analysis FastAPI service happens in the new location (section 2). The user runs the steps manually. Objectives, in order:

1. **Run locally.**
2. **Get it successful:** server starts, `GET /` works, `POST /predict` returns a probability. Inspect `model.pkl` (type, scikit-learn version, features, classes).
3. **Move to Azure:** deploy the working app to the Azure App Service model (`sleekrankingapi-dev` is the known target).

## 2. Code Location and Roles

| Item | Path | Role |
|------|------|------|
| Original (in workspace) | `D:\DiasWorks\SleekOptions\03-ScoringModel\SentimentAnalysis\fastapi-model-app\` | Moved out. No longer there. |
| **New location** | `D:\SentimentAnalysis\fastapi-model-app` | **Working area** for objectives 1 to 3. Treat as disposable: bring results back to this workspace before deleting it. |
| `Meetings/`, `Requirements/` copied into the new location | `D:\SentimentAnalysis\...` | **Context only.** Do not edit them. |
| This workspace | `D:\DiasWorks\SleekOptions` | **Project control and source of truth** for docs. |

Files in the app folder: `main.py`, `schemas.py`, `utils.py`, `requirements.txt`, `Dockerfile`, `.deployment`, `.vscode/settings.json`, `model.pkl` (now downloaded), plus empty `folder.txt` / `foldercontent.txt` and `__pycache__`.

After the move, the new folder is outside the workspace. Search and read tools only cover the workspace, so to continue work on that code, either add the folder to the workspace or paste file contents and command output into the chat.

## 3. Documents Already Created (this folder)

| File | Content |
|------|---------|
| `Sentiment-Analysis-FastAPI-Code-Analysis.md` | Repo overview, runtime flow, deployment flow, findings, KT questions |
| `Sentiment-Analysis-Architecture-Diagram.md` | Mermaid diagrams: context, components, sequence, Azure and Docker deployment, uvicorn question |
| `Sentiment-Analysis-Local-Deployment-Architecture.md` | Local run options (venv, Docker), steps, test requests, expected results |
| `Sentiment-Analysis-Session-Context.md` | This file |

## 4. Key Facts

- **App:** FastAPI, `GET /` health check, `POST /predict`. Takes 11 string fields, uses 5 (`optionPrice`, `OTMPercentage`, `daysToExpiry`, `previousVolume`, `previousOI`), derives 4 more, and sends 9 features to the model. Returns `{"prediction": [class-1 probability]}`. Any error returns HTTP 200 with `{"prediction": []}`.
- **Model:** loaded with `joblib.load('model.pkl')` using a relative path, so the app must start from the folder containing the file. Target is called `label62` in `schemas.py`, and its meaning is unknown.
- **Stack:** Python 3.11, FastAPI 0.115.13, scikit-learn 1.6.1, pandas 2.3.0, numpy 2.3.1.
- **Azure (from `.vscode/settings.json`):** Web App `sleekrankingapi-dev`, resource group `sodev`. No startup command in the repo.
- **Docker:** `python:3.11-slim`, `CMD uvicorn main:app` on port 8000. Not known to be used.

## 5. Decisions and Answers So Far

| Topic | Status |
|-------|--------|
| `model.pkl` | Was missing, now downloaded into the app folder. Not yet inspected. |
| uvicorn | **Needed** to run locally. It is not in `requirements.txt` and FastAPI doesn't install it. Plan: `pip install uvicorn` into the local `.venv` only, and leave `requirements.txt` unchanged until the Azure startup command is known. |
| How to run | **User prefers to run manually.** Steps were given in chat (see section 6). Nothing has been run by the assistant. A command attempt in an earlier turn was cancelled before it ran. |
| Pickle safety | Loading `model.pkl` executes code. Use only if the file came from Vardhan or another trusted source. |

## 6. Manual Run Steps (summary)

From the app folder, in PowerShell:

```powershell
py -0p                                   # confirm Python 3.11 is installed
Get-ChildItem model.pkl                  # confirm the model file is present
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1             # if blocked: Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
python -m pip install --upgrade pip
pip install -r requirements.txt
pip install uvicorn
uvicorn main:app --host 127.0.0.1 --port 8000
```

Then, in a second window: `curl http://localhost:8000/` and a POST to `/predict` (sample payload in `Sentiment-Analysis-Local-Deployment-Architecture.md`, section 4.2). Swagger is at `http://localhost:8000/docs`.

## 7. Open Items

1. User runs the steps above and reports results (output of the server start and of the two test calls).
2. Inspect `model.pkl`: model type, trained scikit-learn version, `feature_names_in_` vs the 9 features in `utils.py`, `classes_`, feature importances.
3. Update `Sentiment-Analysis-Local-Deployment-Architecture.md` with the observed results.
4. Confirm `label62` meaning and whether this model is the alert-scoring model (see `Requirements-Alert-Scoring-and-AI-Confidence.md`) with Vardhan.
5. Settle the uvicorn and Azure startup command question (portal Startup Command, or `pip list` in Kudu).
6. Decide whether to fix the issues listed in the code analysis (error handling, `daysToExpiry` validation, unused code). None have been changed.

## 8. Resume Prompt

Paste this at the start of a new session:

> #ScoringModel Read `03-ScoringModel/Requirements/Sentiment-Analysis-Session-Context.md` and continue. The FastAPI code now lives at `D:\SentimentAnalysis\fastapi-model-app`.
