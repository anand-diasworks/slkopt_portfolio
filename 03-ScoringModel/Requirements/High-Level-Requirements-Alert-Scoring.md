# High-Level Requirements: Alert Scoring and Alert Filtering

**Project:** Scoring Model (`#ScoringModel`)
**Prepared by:** Dias.Works
**Status:** DRAFT for review. Items marked **(Assumption)** are inferred. Items marked **(Open)** are unresolved and listed in section 5.
**Sources:** Requirements and goals given in this session (Nov 2026), Bhargav's directive on the call of 27-Nov-2026, KT-01 minutes (09-Oct-2026), the 26-Sep-2026 elaboration discussion, and the code analysis of the scoring app. Detailed earlier material is in `Design-Arch/` (renamed from the old `Requirements/` folder).

---

## 1. Background and Overview

- Sleek Options generates trading alerts. A proof-of-concept **ML scoring model** exists that predicts how profitable an alert is likely to be. It is a traditional ML model (random forest), not an LLM, built in Python and trained about one year ago. Baseline test accuracy was about 60 to 70%.
- The model is **not deployed today**. It exists as a trained model file, a training notebook, and a small FastAPI app that exposes a `/predict` endpoint.
- Knowledge transfer from Sleek Options (Vardhan) to Dias.Works is under way. Dias.Works takes ownership of productionising, integrating and maintaining the model (KT-01 decision D1).
- **Business intent:** reduce exposure to losing trades. First give every alert a score, then use the score to keep out under-performing alerts, then make the model production-grade and keep it accurate.
- **Scoring bands** (KT-01): the model returns a probability from 0 to 1. It maps to a score of 1 to 5 in 0.2-wide steps. Score 1 is the lowest band (0 to 20%).

> **Change in intent to note:** earlier notes said the model is advisory and must not filter alerts (26-Sep and KT-01, non-goal NG1). Goal 2 below now asks for filtering, on a **directive from Bhargav on the call of 27-Nov-2026**. The older requirements document in `Design-Arch/` needs updating once the filter logic is elaborated and confirmed.

---

## 2. Goals

| # | Goal | Phase |
|---|---|---|
| 1 | **Integrate scoring with SO Alerts, deploy it, and test that every alert has a score.** | Phase 1 |
| 2 | **Add filter logic based on under-performing alerts.** This goal needs further elaboration before build. | Phase 1 |
| 3 | **Productionise, monitor and fine-tune the model.** | Phase 2 |

**Delivery approach:** the plan type is **Sprint (agile, Scrum)**. Work is delivered in short sprints from a prioritised backlog. Goal 2 is elaborated in refinement before it is pulled into a sprint.

| Item | Decision |
|---|---|
| Sprint length | 2 weeks, with progress measured weekly |
| Ceremonies | Common daily stand-ups across the portfolio |
| Backlog tool | Jira. Prasanna to arrange. |
| Project plan | To be built as a later task. The earlier Phase 1 plan is discarded. |

---

## 3. Requirements Synopsis (High-Level)

### Phase 1, Goal 1: Score every alert

| ID | Requirement | Priority |
|---|---|---|
| HL-1 | **Integrate the scoring API with Sleek Options alerts.** When an alert is generated, the system calls the scoring service and assigns a score to that alert. | Must |
| HL-2 | **Prepare model inputs from the alert** and convert the model's probability into a score of 1 to 5 using the agreed bands and a starting threshold of 30%. Fields unknown at alert time must not be used. | Must |
| HL-2a | **Store the score against the alert** (database change) so it is available to the rest of the platform. | Must |
| HL-2b | **Scoring must not delay or block alert publication.** If scoring fails or is slow, the alert still goes out, without a score. **(Assumption)** | Must |
| HL-2c | **Use the existing model as it is.** No retraining or retuning in Phase 1. | Must |
| HL-2d | The threshold and score bands are configurable without a code change. Confirmed. The solution is deferred to the technical approach. | Could |
| HL-2e | Show the score next to the alert in the SO Website. **Unconfirmed.** | Low |
| HL-2f | **Deploy the scoring service and test it end to end,** including that every alert generated after go-live has a score (or a recorded scoring failure). | Must |

### Phase 1, Goal 2: Filter under-performing alerts (needs further elaboration)

| ID | Requirement | Priority |
|---|---|---|
| HL-3 | **Filter out under-performing alerts**, meaning alerts expected to earn little or cause a loss. An alert is under-performing when the scoring algorithm puts it in the lowest band: predicted profit 0 to 20%, raw score 0 to 1, or **Score = 1**. **(See open item 1 on the exact criterion.)** | Must |
| HL-4 | **All alerts with any other score are treated as good alerts** and pass through unchanged. | Must |
| HL-5 | The filter rule is **configurable** (which scores are filtered) and can be switched on or off without a code change. Confirmed. The solution is deferred to the technical approach. | Should |
| HL-6 | **Filtered alerts are recorded, not silently lost**, so the filter can be reviewed and its effect measured. Confirmed. | Should |
| HL-7 | **Failure behaviour:** what happens to an alert with no score (scoring failed). The earlier assumption was to treat it as good and not filter it. **Further elaboration required.** | Must |

What "filter out" means, where it runs, and who it affects are not yet defined. These are the elaboration items in section 5 (items 3 and 4).

### Phase 2, Goal 3: Productionise, monitor and fine-tune

The goal was given at a high level. The items below are an initial breakdown for refinement. **(Assumption)**

| ID | Requirement | Priority |
|---|---|---|
| HL-8 | **Productionise:** harden the scoring service for production use: secured endpoint, secrets handling, proper logging and error responses, pinned dependencies, repeatable deployment, and a documented runbook. | Must |
| HL-9 | **Monitor:** track service health, latency and failures, and the share of alerts scored. Compare predicted probability with actual outcome and detect drift. | Must |
| HL-10 | **Fine-tune the model:** produce a per-score accuracy breakdown, retrain on current data, retune the 30% threshold, and evaluate new versions against the current baseline before promotion. | Must |
| HL-11 | **Version tracking:** record the model version used for each score, so results can be traced. | Should |
| HL-12 | **Retraining process:** agree cadence and ownership, and consider an automated pipeline (tools such as MLflow were suggested). | Should |
| HL-13 | Review the filter rule (HL-3) against measured accuracy, and adjust which scores are filtered. | Should |

### Beyond Phase 2 (carried forward, not prioritised)
- AI confidence indicator (Red/Orange/Green from an external LLM), informational only.
- Possible dynamic re-scoring. **(Open)**

---

## 4. Tech Stack and Deployment

### 4.1 Scoring service (from the code analysis)

| Item | Detail |
|---|---|
| Language and framework | Python 3.11, FastAPI |
| ML | scikit-learn 1.6.1 (model loaded with joblib from `model.pkl`), pandas, numpy |
| API | `GET /` health check. `POST /predict` takes the alert fields and returns the class-1 probability. |
| Model features | 9 features: 5 from the alert (option price, OTM %, days to expiry, previous volume, previous open interest) and 4 derived (interaction and ratio terms) |
| Server | uvicorn is needed to run the app and is not listed in `requirements.txt`. Add it with a pinned version before deployment. |
| Local run | Virtual environment, `uvicorn main:app`, test with the health check and a `/predict` call |

### 4.2 Existing platform it connects to

| Component | Role (from the KT sessions) |
|---|---|
| TGet (C#, .NET) on the production VM | Fetches market data, runs the alert algorithm and generates alerts |
| Production database (SQL Server, to confirm) | Stores alerts. A database trigger is the proposed way to call the scoring service (KT-01). A new score column is added. |
| SO Web API and SO Website | Read alerts from the database and display them. The UI may show the score. |

### 4.3 Deployment options for the scoring service

| Option | Status |
|---|---|
| **Azure Function** (consumption-style hosting) | Original intent. Feasibility is to be researched. |
| **Azure App Service (zip or container)** | The code already contains deployment settings for an App Service web app and a Dockerfile. Not confirmed as the target. |
| **Local / VM** | The existing service runs locally first, with no code changes, before any Azure deployment. |

**Plan:** the earlier Phase 1 plan is discarded. A new plan will be built as a later task, as sprints (section 2).

**Operational notes for deployment**
- Pin all package versions. Check that `model.pkl` was trained on the same scikit-learn version.
- Secure the endpoint (function key or network restriction) and keep secrets out of code.
- Add real logging and clear error responses. Today the app returns an empty result with HTTP 200 on any error.
- Measure latency and cold start, because scoring must not delay alerts (HL-2b).

---

## 5. Open Items

| # | Open item | Owner | Affects |
|---|---|---|---|
| 1 | **Exact filter criterion.** The request gives three forms: profit 0 to 20%, raw score 0 to 1, and Score = 1. A probability between 0 and 1 covers every alert, so "raw score 0 to 1" probably means the 0-to-5 scale or the lowest band. Confirm that all three mean the same thing: **score band 1 (probability below 0.2)**. | Sleek Options / Vardhan | HL-3, HL-4 |
| 2 | **Score definition.** The 26-Sep notes say 0 to 5 by predicted profit range. KT-01 says 1 to 5 by probability band. Confirm which is correct. | Vardhan / Anand | HL-2, HL-3 |
| 3 | **What "filter out" means.** Is the alert hidden from users on the SO Website, not sent to the webhook or trading, not published at all, or only marked? | Bhargav / Sleek Options | Goal 2 |
| 4 | **Where the filter runs and who is affected:** all users, or specific products (for example the alert feed versus automated IBKR trading)? | Bhargav / Sleek Options | Goal 2 |
| 5 | **Accuracy needed to filter safely.** The baseline is about 60 to 70%, and no per-score accuracy is known. Filtering on band 1 may remove good alerts. Needs the per-score accuracy breakdown before the filter goes live. | Vardhan / Bhargav | Goal 2 |
| 6 | **Goal 2 elaboration.** Goal 2 is in Phase 1 but needs a refinement session before it is pulled into a sprint. Decide who attends and when. | Anand / Bhargav | Goal 2 |
| 7 | **Exact profit threshold and per-score accuracy** from the training notebook. | Vardhan | HL-2, HL-3, HL-10 |
| 8 | **Deployment approach** for the scoring service (Azure Function or another). | Dinesh / Prakyath | Section 4 |
| 9 | **How the trigger call is made** so alert generation is not delayed: wait for the answer, or call and continue. | Dinesh / Vardhan | HL-1, HL-2b |
| 10 | **Is the score shown in the SO Website,** and in what form? Unconfirmed, low priority. | Bhargav / Sleek Options | HL-2e |
| 11 | **Model identity.** The scoring app calls its output a "Sentiment Score" and uses a target named `label62`, and returns one probability. Confirm it is the same model as the 0-to-5 alert scoring model. | Vardhan | All |
| 12 | **Access.** NDA formalities gate the notebook, model file and data-set query. | Prasanna / Anand | Phase 1 |
| 13 | **Sprint set-up (remaining):** the product owner on the Sleek Options side and the definition of done. Sprint length, ceremonies and Jira are decided (section 2). Jira is to be arranged by Prasanna. | Anand / Prasanna | Delivery |
| 13a | **HL-7 elaboration:** what happens to an alert with no score. | Bhargav / Anand | HL-7 |
| 13b | **Build the new plan** as a later task. | Anand | Delivery |
| 14 | **Phase 2 detail:** breakdown of Goal 3 into stories, retraining cadence and ownership, and data-set requirements. | Bhargav / Anand | Goal 3 |
| 15 | **Commercial:** by process, estimate the effort in hours. Work of **80 hours or less is covered by the contract**. Additional hours are billed. Rates are not part of these requirements. | Dias.Works | Scope |
