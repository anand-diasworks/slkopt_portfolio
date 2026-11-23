# KT-01 — Scoring Model Knowledge Transfer

**Project:** Scoring Model (`#ScoringModel`)
**KT Series:** Session 01 of ongoing series
**Date:** 09 October 2026
**Covers:** Part 1 — scoping recap &amp; alignment of the 26-Sep-2026 discussion

| | |
|---|---|
| **Presented by** | Anand Kasiraju (Dias.Works) — walking the team through the agreed requirement |
| **SME** | Vardhan (Sleek Options) — confirming / correcting |
| **Attendees** | Dinesh Vemana, Prasanna, Prakyath (Dias.Works, new) |

> **KT series note:** This is **KT-01**. KT sessions are numbered sequentially and continue through the scoring model handover. KT-01 establishes the shared understanding (recap of the 26-Sep scoping); KT-02 onward go into the notebook, training pipeline, and deployment.

---

## 1. What the Scoring Model Is

- A capability that **improves the quality of alerts** Sleek Options sends out for trading — by attaching a confidence/quality signal to each alert.
- Takes an **alert as input** and outputs a **score from 0 to 5** (a ranking).
- The score represents a **predicted profit bucket**, derived from how similar alerts have historically performed in the Sleek Options database (at what percentages traders bought/exited, and the resulting quality of the alert — good / medium / bad confidence).
- Originally scoped from a discussion on **25–26 September 2026**.

### 1.1 Score → predicted profit bucket

| Score | Predicted profit range |
|---|---|
| 1 | 0 – 20% (positive and negative both) |
| 2 | 20 – 40% |
| 3 | 40 – 60% |
| 4 | 60 – 80% |
| 5 | 80%+ (100% or more) |

The band boundaries are **data-driven** — the historical data determines where an alert lands.

---

## 2. Nature of the Model

- **Not a filter.** It does not pass or reject alerts. It is a **learning/confidence signal** that informs the trader's decision and acts as training data for the ML model.
- **Does not touch alert generation.** The alert-generation process is unchanged ("set in stone"); scoring only consumes data available at the time of the alert.
- Informed by **historical performance of similar alerts** — internal data only.
- A **data set** was assembled from available features at alert time; more features would improve it.

---

## 3. Training & Currency

- Model was **trained ~1 year ago** (a one-time training event, not a year of continuous training).
- Training data: **all alerts** available at the time, going back to ~2018/2020.
- Weights need to be **kept current through periodic retraining** — this is part of ongoing maintenance.
- Retraining can either re-run on fresh data, or introduce **new features** to improve the model.

---

## 4. Business Intent (Bhargav's concern — carried into KT)

- Primary concern: **eliminate bad (losing) alerts**, not just maximise upside.
- A **score 5 (>80%)** = strong winning confidence; the low end = losing confidence; the middle is the grey zone.
- Business goal: **optimise the winning rate** and reduce exposure to losers.

---

## 5. Open Items raised in KT-01

| # | Item | Status |
|---|---|---|
| 1 | **Per-score accuracy breakdown** — what % of alerts at each score band (1–5) were correctly predicted. To be retrieved from the training notebook. | Open — Vardhan |
| 2 | **Is the model dynamic?** | Answered — static today; retraining needed to improve/make it dynamic. |
| 3 | **Can Dias.Works take ownership?** | Yes — Dias.Works productionises, integrates, retrains. |
| 4 | **AI confidence indicator** (Red/Orange/Green via external LLM, on top of the ML score) — new feature, UI-oriented, needs separate scoping (use cases, data sources, LLM choice, latency). | Open — scoping item |
| 5 | **Model retraining cadence &amp; ownership** going forward. | Open — to agree as part of engagement scope |

---

## 6. Tech Notes

- Model is implemented in **Python** (Jupyter notebook for training). Prakyath (Python-capable) joining supports takeover.
- Deliverable from training is a **model artifact** (pickle) consumed by a prediction endpoint — detailed in KT-02.

---

## 7. Handover to KT-02

At the end of KT-01, Vardhan began the technical walkthrough (notebook + flow), which is captured in the KT-01 session MoM Part 2 and the flow note. KT-02 continues with the training pipeline deep-dive, data set access (post-NDA), and deployment approach.

**Related artifacts:**
- `MoM-09-Oct-2026-Scoring-Model-KT.md` — combined session minutes (Parts 1 &amp; 2)
- `Notes-scoringFlow-09-Oct-2026.txt` — flow captured during Vardhan's code walkthrough
- `Discussion-26-Sep-2026-Scoring-Algorithm.md` — original scoping discussion
- `Requirements-Alert-Scoring-and-AI-Confidence` (Requirements folder) — derived requirements

---

*Dias.Works | KT-01 — Scoring Model, 09 October 2026.*
