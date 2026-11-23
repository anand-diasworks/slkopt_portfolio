# Requirements Document — Alert Scoring & AI Confidence Indicator

| | |
|---|---|
| **Feature** | Alert Scoring (Phase 1) · Model enhancements and AI Confidence Indicator (Phase 2 / Future) |
| **Platform** | SleekOptions Platform |
| **Source** | Elaboration session, 26 September 2026 (discussion notes) · Scoring Model KT-01, 09 October 2026 (minutes and flow notes) |
| **Prepared by** | Dias.Works |
| **Status** | Draft, organised in two phases for scoping and prioritisation |
| **Engagement note** | Distinct platform feature. **Not** in scope of Signals Integration or Production Support. To be scoped and quoted separately. |

> Items marked **(Assumption)** are inferred and need confirmation. Items marked **(Open)** are unresolved decisions. Phase 2 / Future has **not been discussed yet**; it is recorded so nothing from the 26-Sep discussion is lost.

---

## 1. Purpose & Background

The SleekOptions platform generates trading alerts. A proof-of-concept **ML scoring model** already exists that scores each alert by predicted profitability. The business wants to:

1. **(Phase 1)** put the existing scoring code into the platform so every alert receives a score, and
2. **(Phase 2 / Future)** later improve the model and add a complementary **AI confidence indicator** that uses external market context.

The guiding business intent (Bhargav): the priority is **reducing exposure to losing trades**, not maximising upside prediction. Both signals are **advisory**; they inform the trader and do not change or block the trading algorithm.

---

## 2. Phasing Overview

| Phase | Focus | What it contains | Status |
|---|---|---|---|
| **Phase 1** | Integrate the existing scoring code so alerts get a score | Deploy the existing model as a scoring service; call it when an alert is generated; prepare inputs; turn the model probability into a score of 1 to 5; store the score against the alert; show it if the UI is in scope | Discussed (26-Sep and KT-01, 09-Oct). Ready for scoping |
| **Phase 2 / Future** | Enhancements to the ML model and the AI confidence indicator | Per-score accuracy breakdown, retraining, experiments, version tracking, dynamic scoring; AI Red / Orange / Green indicator | **Not discussed yet.** No commitment on scope, timing or effort |

**Boundary rule:** Phase 1 uses the model **as it is today** (no retraining, no change to accuracy). Anything that changes the model, measures it further, or adds the AI colour is Phase 2.

**Item at the boundary:** recording the model version with each score (P2-A4) is small if done during the Phase 1 database change. To be decided at scoping.

---

## 3. Goals & Non-Goals

### 3.1 Goals

| ID | Goal | Phase |
|---|---|---|
| G1 | Move the alert scoring model from proof of concept to a production-usable capability, so every alert gets a score. (Keeping it accurate over time is Phase 2.) | 1 |
| G2 | Provide per-score reliability data so score bands can be trusted for decision-making. | 2 |
| G3 | Introduce an AI confidence indicator (Red / Orange / Green) alongside each alert. | 2 |
| G4 | Help traders make better entry, exit and position-sizing decisions. | 1 (score) and 2 (more signals) |

### 3.2 Non-Goals (both phases)
- NG1. The scoring model is **not** an alert filter. It does not auto-pass or auto-reject alerts.
- NG2. Neither signal alters, delays, or blocks the trading algorithm or the alert itself.
- NG3. No automated trade execution is introduced by this feature.

---

## 4. Phase 1 — Integrate the Existing Scoring Code

### 4.1 Objective
Take the existing proof-of-concept scoring code into the SleekOptions platform so that **each alert receives a score**, stored with the alert. The model is used as it is today.

### 4.2 Scope

**In scope**
- Deploy the existing model as a scoring service (decision on approach is part of Phase 1).
- Call the service when an alert is generated.
- Prepare the model inputs from the alert.
- Turn the model output into a score of 1 to 5.
- Store the score against the alert (database change).
- Show the score next to the alert, if the UI is in scope **(Open)**.

**Not in Phase 1**
- Retraining or retuning the model.
- Per-score accuracy breakdown as a product feature, model version tracking, dynamic scoring (Phase 2).
- The AI confidence indicator (Phase 2).
- Any change to alert generation or the trading algorithm.

### 4.3 Baseline (current state)
- Proof of concept, **not deployed**. Exists as a trained model file and a training notebook.
- **Traditional ML model**, not an LLM (random forest; XGBoost and linear regression were also tried). Built in Python (pandas, NumPy, scikit-learn, matplotlib).
- Trained about **1 year ago** on about 440K cleaned historical alert rows; not retrained since.
- Test-set accuracy about **60 to 70%** at training time.
- **Static** at call time: one score per call, no live update.
- Advisory only; it does not change the alert-generation process.

**Flow (from KT-01)**

1. An alert is generated.
2. A database trigger calls the scoring service's `/predict` endpoint (similar to the webhook pattern).
3. The service transforms the alert into model inputs.
4. The model returns the **probability** that the alert will make a profit over a threshold. The starting threshold is **30%**, historically the best performing.
5. The probability (0 to 1) is placed in a band to give the score.
6. The score is stored against the alert (target state; nothing is stored today).

**Model inputs**

| Input | Type |
|---|---|
| Alert id, symbol, option symbol, option price, option type, previous volume, previous open interest | Direct from the alert |
| OTM percentage, days to expiry | Calculated |

Peak profit % and latest profit % are training-only fields. They are unknown at alert time and **must not** be used for prediction.

**Score bands (from KT-01)**

| Probability | Score |
|---|---|
| 0 to 0.2 | 1 |
| 0.2 to 0.4 | 2 |
| 0.4 to 0.6 | 3 |
| 0.6 to 0.8 | 4 |
| 0.8 and above | 5 |

> **(Open)** The 26-Sep notes described the same five bands as **predicted profit ranges** (1 = 0 to 20% profit, up to 5 = 80%+) and a scale of 0 to 5. KT-01 describes **probability bands** and a scale of 1 to 5. Confirm which is correct (P1-Q2).

### 4.4 Functional Requirements

| ID | Requirement | Priority | Origin |
|---|---|---|---|
| P1-FR1 | The system shall accept an alert and return a profitability score for it. | Must (exists in the PoC) | FR-A1 |
| P1-FR2 | The system shall prepare the model inputs from the alert as listed in 4.3, calculating OTM percentage and days to expiry, and shall not use fields that are unknown at alert time. | Must | KT-01 |
| P1-FR3 | The system shall convert the model probability into a score of 1 to 5 using the bands in 4.3, with a starting threshold of 30%. | Must | KT-01 (decision D2) |
| P1-FR4 | The system shall expose the model as a separate scoring service with a `/predict` endpoint that loads the trained model file. The hosting approach (Azure Function or other) is open. | Must | KT-01 (decision D3) |
| P1-FR5 | The system shall call the scoring service when an alert is generated (database trigger). | Must | KT-01 |
| P1-FR6 | The system shall store the score against the alert (database change: a new column). | Must | KT-01 (decision D5); FR-A3 |
| P1-FR7 | The system shall make the stored score available for display alongside the alert. Whether it is rendered in the UI in Phase 1 is open. | Should | FR-A3; KT-01 ("optionally render") |
| P1-FR8 | If scoring is slow or unavailable, the alert shall still be published without a score. **(Assumption)** | Must | NG2 |
| P1-FR9 | The score threshold should be changeable without a code change, so it can be tuned later. **(Assumption)** | Could | KT-01 (decision D2) |

### 4.5 Business Rules
- P1-BR1. Low scores (for example 1 and 2) indicate likely poor performers; the priority is reliably identifying these to **avoid losses**. (BR-A1)
- P1-BR2. The score is advisory. The decision to act on it (filter, size, skip) is a product or trader decision, not an automated action. (BR-A2, NG1)

### 4.6 Non-Functional Requirements
- P1-NFR1. Scoring must not delay alert publication. (NFR-A1)
- P1-NFR2. The existing model is used as is, with baseline accuracy of about 60 to 70%. The accuracy acceptable for go-live is to be agreed. **(Open)** (NFR-A2)

### 4.7 Proposed Acceptance Criteria **(Assumption)**
- Every alert generated after go-live has a score of 1 to 5 stored against it, or no score if scoring failed (P1-FR8).
- Alert publication is not noticeably delayed (limit to agree).
- The stored score matches the model output for the same alert and threshold.
- The score is visible next to the alert, if UI display is in Phase 1.

### 4.8 Dependencies & Assumptions
- P1-D1. NDA formalities are completed, which unlocks access to the model, notebook and data-set query (KT-01 decision D4).
- P1-D2. Vardhan's knowledge-transfer sessions continue (KT-02 onward).
- P1-D3. Dias.Works takes ownership of the scoring model: productionise, integrate and maintain (KT-01 decision D1).
- P1-D4. A database change (new score column) and the alert trigger can be made. **(Assumption)**
- P1-D5. The existing scoring code and notebook are available and can yield a per-score accuracy breakdown. (A1; Vardhan to confirm)
- P1-D6. If the score is shown in the UI, a UI surface exists or will be extended. (A4)
- P1-D7. This is a **separate engagement** from Signals Integration and Production Support, scoped and quoted independently. (A5)

### 4.9 User Stories
- US-1. As a trader, I want a score on each alert so I can gauge its historical profitability profile.
- US-6. As the business owner, I want losing alerts flagged so exposure to bad trades is reduced. (Reliability of the flag is limited by the baseline accuracy until Phase 2.)

### 4.10 Open Questions

| # | Question | Owner | Source |
|---|---|---|---|
| P1-Q1 | Which deployment approach for the scoring service (Azure Function or other)? | Dinesh / Prakyath | KT-01 decision D3 |
| P1-Q2 | Which score definition is correct: 1 to 5 by probability band (KT-01) or 0 to 5 by predicted profit range (26-Sep)? | Vardhan / Anand | New (this review) |
| P1-Q3 | What are the exact profit threshold and the per-score accuracy in the training notebook? | Vardhan | KT-01 action 5; Q1 |
| P1-Q4 | What accuracy is acceptable for the existing model to go live? | Bhargav + Anand | NFR-A2; Q3 |
| P1-Q5 | Is the score shown in the UI in Phase 1, and in what form (column, badge)? | Bhargav / Sleek Options | KT-01 |
| P1-Q6 | How is the trigger call made so alert generation is not delayed (wait for the answer or call and continue)? | Dinesh + Vardhan | NFR-A1 (new) |

### 4.11 Next Steps (Phase 1)

| # | Action | Owner |
|---|---|---|
| 1 | Complete NDA formalities to unlock access to code, notebook and data set. | Dinesh (lead), Prasanna (NDA), Shekhar / Vinod |
| 2 | Share notebooks, model files and the data-set construction query. | Vardhan (after Sleek Options approval) |
| 3 | Research the deployment approach for the scoring service. | Dinesh / Prakyath |
| 4 | Confirm the per-score accuracy and exact profit threshold from the notebook (KT-02). | Vardhan |
| 5 | Scope and quote Phase 1 separately from current engagements. | Dias.Works |

---

## 5. Phase 2 / Future — Model Enhancements and AI Confidence Indicator

> **Not discussed yet.** Everything below is carried from the 26-Sep discussion and KT-01 so it is not lost. Priorities are indicative. There is no commitment on scope, timing or effort.

### 5.1 Feature A — Enhancements to the ML Model

| ID | Requirement | Priority (indicative) | Origin |
|---|---|---|---|
| P2-A1 | The system shall expose a **per-score accuracy breakdown**: the historical hit-rate at each score band, so reliability per band is visible. | Must | FR-A2 |
| P2-A2 | The system shall support **periodic retraining** on updated historical data. | Must | FR-A4 |
| P2-A3 | New model versions and experiments shall be evaluated against the current baseline before promotion. | Should | FR-A5 |
| P2-A4 | The system should record the model version used to produce each score, for traceability. | Should | FR-A6 |
| P2-A5 | The system may support **dynamic / live re-scoring** as market conditions change. **(Open)** | Could | FR-A7 |
| P2-A6 | The system should monitor predicted probability against actual outcome and detect drift. | Should | KT-01 |
| P2-A7 | The 30% threshold should be retuned on more current data. | Should | KT-01 (decision D2) |
| P2-A8 | Retraining should be supported by an automated pipeline (tools such as MLflow were suggested). **(Assumption)** | Could | KT-01 |

**Non-functional**
- P2-NFR1. An improvement target for model accuracy is to be agreed; the baseline is about 60 to 70%. **(Open)** (NFR-A2)
- P2-NFR2. Retraining cadence and ownership are to be defined (NFR-A3).

### 5.2 Feature B — AI Confidence Indicator (New)

**Concept.** A second, **complementary** signal to the score. When an alert is published, an external LLM (for example Grok or ChatGPT) is queried with the alert details plus external market context. Its response is turned into a traffic-light colour:

| Colour | Meaning |
|---|---|
| 🟢 Green | Strong positive signal from external AI |
| 🟠 Orange | Uncertain / mixed |
| 🔴 Red | Negative signal |

The two signals are distinct and run in parallel:
- **ML score** is based on **internal** historical data.
- **AI colour** is based on **external** data (market indicators, news, public knowledge) via LLM / RAG.

| ID | Requirement | Priority (indicative) | Origin |
|---|---|---|---|
| P2-B1 | On alert publication, the system shall query an external AI / LLM with the alert and relevant external context. | Must | FR-B1 |
| P2-B2 | The system shall map the AI response to a Red / Orange / Green indicator. | Must | FR-B2 |
| P2-B3 | The indicator shall be displayed alongside the alert and its ML score. | Must | FR-B3 |
| P2-B4 | The AI query and indicator shall run **asynchronously** and must not block or delay the alert or any trade. | Must | FR-B4 |
| P2-B5 | The indicator may update if the AI re-evaluates (for example colour changes over time) to signal changing conditions. | Should | FR-B5 |
| P2-B6 | The system should record which AI model or source and prompt produced each indicator, for traceability. | Should | FR-B6 |
| P2-B7 | The AI source (Grok / ChatGPT / other) should be configurable. **(Assumption)** | Could | FR-B7 |

**Business rules**
- P2-BR1. The AI colour is **purely informational**. It does not change the alert, the ML score, or the trading algorithm. (BR-B1, NG2)
- P2-BR2. The trader decides how to use the colour, for example position sizing, earlier exit, or choosing between exit 2 and exit 3. (BR-B2)

**Non-functional**
- P2-NFR3. **Latency isolation:** AI processing must be fully decoupled from the alert and trade path (asynchronous, best effort). (NFR-B1)
- P2-NFR4. **Graceful degradation:** if the AI source is slow or unavailable, the alert and score still surface without the colour. (NFR-B2)
- P2-NFR5. Cost and rate limits of the external LLM are to be considered in design. **(Assumption)** (NFR-B3)

### 5.3 User Stories (Phase 2)
- US-2. As a trader, I want to know how reliable each score band is so I know which scores to trust.
- US-3. As a trader, I want a Red / Orange / Green indicator reflecting current external market sentiment so I have a second, independent view.
- US-4. As a trader, when I see a strong Green with a high score, I want the confidence to increase my position size.
- US-5. As a trader, when the colour shifts quickly, I want to be prompted to consider an earlier exit.
- US-7. As the platform owner, I want the model retrained on a defined cadence so accuracy does not drift.

### 5.4 Use Cases (Phase 2)
- UC-1. **Position sizing at entry:** strong Green and a high score, so the trader may increase quantity.
- UC-2. **Exit timing:** rapidly changing colour, so the trader prepares to exit earlier; helps choose between exit 2 and exit 3.
- UC-3. **Loss avoidance:** low score and Red, so the trader may reduce or skip.

### 5.5 Dependencies & Assumptions (Phase 2)
- P2-D1. Historical alert outcome data is available and sufficient for retraining. (A2)
- P2-D2. Access to an external LLM (Grok / ChatGPT / other) with acceptable cost and rate limits. (A3)
- P2-D3. The UI can be extended to show the colour next to each alert. (A4)
- P2-D4. Phase 1 is in place, so alerts already carry a stored score.

### 5.6 Open Questions (Phase 2)

| # | Question | Owner | Source |
|---|---|---|---|
| P2-Q1 | Is dynamic / live re-scoring required, or is static-at-call-time enough? | Bhargav / Sleek Options | FR-A7; Q2 |
| P2-Q2 | Which LLM / source for the AI indicator, and what external data feeds it (market indicators, news, RAG corpus)? | Bhargav / Sleek Options | Q4 |
| P2-Q3 | How should the colour surface in the UI (badge, cell colour, tooltip with rationale)? | Bhargav / Sleek Options | Q5 |
| P2-Q4 | What retraining cadence and ownership (who retrains, how often, promotion process)? | Bhargav + Anand | Q6 |

*Former Q7 (is the AI indicator in Phase 1 of the feature?) is answered by this structure: the AI indicator is Phase 2 / Future.*

### 5.7 Next Steps (Phase 2, when taken up)

| # | Action | Owner |
|---|---|---|
| 1 | Define the AI confidence indicator: use cases, data sources, LLM choice, latency approach, UI surfacing. | Bhargav / Sleek Options |
| 2 | Agree model retraining cadence and ownership as part of engagement scope. | Bhargav + Anand |
| 3 | Define data-set requirements for retraining. | Dinesh + Vardhan |
| 4 | Scope and quote Phase 2 separately. | Dias.Works |

---

## 6. Traceability to the Previous Version

| Previous ID | Now | Phase |
|---|---|---|
| G1 / G2 / G3 / G4 | G1 / G2 / G3 / G4 (phase shown in 3.1) | 1, 2, 2, 1 and 2 |
| NG1 to NG3 | NG1 to NG3 | Both |
| FR-A1 | P1-FR1 | 1 |
| FR-A2 / FR-A4 / FR-A5 / FR-A6 / FR-A7 | P2-A1 / P2-A2 / P2-A3 / P2-A4 / P2-A5 | 2 |
| FR-A3 | P1-FR6, P1-FR7 | 1 |
| BR-A1, BR-A2 | P1-BR1, P1-BR2 | 1 |
| NFR-A1 | P1-NFR1 | 1 |
| NFR-A2 | P1-NFR2 (go-live), P2-NFR1 (improvement target) | 1 and 2 |
| NFR-A3 | P2-NFR2 | 2 |
| FR-B1 to FR-B7 | P2-B1 to P2-B7 | 2 |
| BR-B1, BR-B2 | P2-BR1, P2-BR2 | 2 |
| NFR-B1 to NFR-B3 | P2-NFR3 to P2-NFR5 | 2 |
| US-1, US-6 | US-1, US-6 | 1 |
| US-2, US-3, US-4, US-5, US-7 | Same | 2 |
| UC-1 to UC-3 | Same | 2 |
| A1 / A4 / A5 | P1-D5 / P1-D6 / P1-D7 | 1 |
| A2 / A3 | P2-D1 / P2-D2 | 2 |
| Q1 / Q3 | P1-Q3 / P1-Q4 | 1 |
| Q2 / Q4 / Q5 / Q6 | P2-Q1 / P2-Q2 / P2-Q3 / P2-Q4 | 2 |
| Q7 | Answered by the phasing | n/a |
| New in this version | P1-FR2 to P1-FR5, P1-FR8, P1-FR9, P1-NFR2 note, P2-A6 to P2-A8, P1-Q1, P1-Q2, P1-Q5, P1-Q6 | From KT-01 and this review |

---

*Dias.Works | Requirements organised in two phases from the 26 September 2026 elaboration session and the 09 October 2026 KT-01 session. Draft for review.*
