# Minutes of Meeting — Scoring Model KT (09 October 2026)

**Project:** Scoring Model (`#ScoringModel`)
**Session:** Knowledge Transfer — KT-01 (Scoring Algorithm)
**Date:** 09 October 2026
**Format:** Two parts — Part 1 (recap of 26-Sep-2026 scoping discussion), Part 2 (KT walkthrough)

| | |
|---|---|
| **Sleek Options** | Vardhan (developer / outgoing SME) |
| **Dias.Works** | Anand Kasiraju (PM), Dinesh Vemana (Lead Developer), Prasanna (Coordinator), **Prakyath (new team member — introduced)** |

> **Note:** Prakyath was introduced to the team in this session and will be part of the Scoring Model KT series going forward. This is the first KT (KT-01); further KT sessions are planned.

---

## 1. Purpose

Transfer knowledge of the existing alert **scoring model** (proof-of-concept) from Sleek Options (Vardhan) to Dias.Works, as Dias.Works takes ownership of productionising, integrating, and maintaining it. Part 1 re-aligned the team on the 26-Sep scoping discussion; Part 2 walked through the model flow and the training notebook.

---

## 2. Key Points (combined)

- The scoring model is a **proof-of-concept, not yet deployed** — exists as code (a trained model `pkl` file + a training notebook). It takes an alert and returns a **score 0–5** representing a predicted profit bucket, derived from how similar historical alerts performed.
- It is a **traditional ML model** (random forest; XGBoost and linear regression also trialled), built in **Python** (pandas, NumPy, scikit-learn, matplotlib). Trained ~1 year ago on historical alerts (~440K rows after cleaning; data from ~2018/2020 onward).
- The model is **advisory, not a filter** — it informs the trader's decision (confidence in an alert); it does not change the alert-generation process or block trades.
- **Deployment intent:** a separate **FastAPI** service that loads the model `pkl` and exposes a `/predict` endpoint. A caller (DB trigger, similar to the webhook pattern) invokes `/predict` on alert generation. Originally envisaged as an **Azure Function**; deployment approach now open for Dias.Works to decide.
- **Flow confirmed** (see KT-01 document and `Notes-scoringFlow-09-Oct-2026.txt`): alert generated → transform input to model features → `predict` / `predict_proba` → probability (0–1) → bucket into score 1–5.
- **Threshold:** probability represents the chance of the alert making profit over a threshold; baseline **30%** (chosen historically as the best-performing threshold). Start with 30%, tune later with retraining.
- **Score buckets:** probability 0–0.2 → 1, 0.2–0.4 → 2, 0.4–0.6 → 3, 0.6–0.8 → 4, 0.8+ → 5.
- **Model input (raw):** alert id, symbol, option symbol, option price, option type, OTM percentage, days to expiry, previous volume, previous open interest. OTM% and days-to-expiry are **calculated**; the rest are direct data points. (`peak profit %` and `latest profit %` are training-only / historical fields — must NOT be in prediction input, as they are unknown at alert time.)
- **Response:** today the API just processes and returns a prediction (float score / probability); nothing persisted on the ML side. Target state: store the score against the alert (schema change — add a column), optionally render on the UI.
- **Retraining / maintenance:** model is static today. Ongoing maintenance = monitor predicted probability vs actual outcome, detect drift, refresh the static data set with current data, retrain, and swap the `pkl`. Tools suggested for automated retraining pipelines: **MLflow / ZenFlow**. Training always happens in the notebook; the exported `pkl` is referenced by the API.
- Open feature (from 26-Sep): **AI confidence indicator** (Red/Orange/Green via external LLM) — a separate new feature, more UI-oriented, to be scoped. Not part of core scoring.

---

## 3. Decisions

| # | Decision | Owner |
|---|---|---|
| D1 | Dias.Works takes ownership of the scoring model — productionise, integrate, and maintain. | Anand Kasiraju |
| D2 | Start with the existing **30% threshold**; retrain/retune later on more current data. | Dinesh Vemana / Vardhan |
| D3 | Deployment approach (Azure Function vs other) is **open** — Dias.Works to research and decide. | Dinesh Vemana |
| D4 | Model/code/notebook/data set access to be granted **after NDA formalities** — targeted for Monday. | Prasanna (NDA); Anand / Shekhar / Vinod (process) |
| D5 | Scoring score to be persisted against the alert (schema change) once integrated. | Dinesh Vemana |

---

## 4. Action Items

| # | Action | Owner | Target |
|---|---|---|---|
| 1 | Complete NDA formalities to unlock access to code, notebook, and data set. | Dinesh Vemana (lead) + Prasanna (NDA), Shekhar/Vinod | By Mon 13 Oct |
| 2 | Share scoring notebook(s), model files, and data set construction query. | Vardhan (after Sleek Options approval) | After Monday |
| 3 | Share the logical flow (captured) with the team. | Vardhan | Done (WhatsApp) |
| 4 | Research deployment approach for the FastAPI scoring service. | Dinesh Vemana / Prakyath | Ongoing |
| 5 | Confirm per-score accuracy breakdown and the exact profit threshold from the notebook. | Vardhan | KT-02 |
| 6 | Define data-set requirements for retraining. | Dinesh Vemana + Vardhan | Monday |

---

## 5. Next Session

- **KT-02:** Monday (IST) / Sunday evening (US time), 9:00 AM IST. A recurring KT series is set up for the week; unused slots will be cancelled.
- Agenda to continue: notebook deep-dive (training pipeline, feature engineering), data set access, deployment approach.

---

*Dias.Works | Minutes of Meeting — Scoring Model KT-01, 09 October 2026.*
