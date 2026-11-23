# Discussion Notes — Alert Scoring Algorithm & AI Confidence Indicator

**Extracted from:** Elaboration Session — 26 September 2026
**Participants:** Bhargav Kandula, Vardhan — Sleek Options | Anand Kasiraju — Dias.Works
**Scope:** SleekOptions Platform — Feature discussion (separate from Signals Integration Phase 1)

> **Note:** This discussion occurred during the 26-Sep-2026 elaboration session, between the Production Support topic and the Signals Integration topic. It is captured separately as it covers a distinct platform feature not in scope for either current engagement.

---

## 1. Current State of the Scoring Model

**Vardhan** explained the current proof-of-concept:

- The model is **not yet deployed** — it exists as a proof of concept.
- It takes an **alert as input** and outputs a **score from 0 to 5**.
- The score represents **predicted profit buckets** based on how similar historical alerts have performed in the Sleek Options database:

| Score | Predicted profit range |
|---|---|
| 1 | 0 – 20% (includes losses) |
| 2 | 20 – 40% |
| 3 | 40 – 60% |
| 4 | 60 – 80% |
| 5 | 80%+ (100%, 120%, etc.) |

- The model is **not a filter** — it does not pass or reject alerts. It scores them; what to do with the score is a product decision.
- The scoring is **static at call time** — when the API is called with an alert, it returns a score once. There is no continuous/live update.
- The underlying algorithm is a **traditional ML model** (not an LLM / generative AI), trained on historical alert data.
- Model accuracy on the test set was approximately **60–70%** at the time of training.
- The model was trained **approximately one year ago** — it is a baseline and has not been retrained since.
- Vardhan noted the weights need to be kept updated through periodic retraining; this is part of ongoing maintenance.

---

## 2. What Bhargav Wants to Know

Bhargav's primary concern is **eliminating bad alerts (losing trades)** — not maximising profit prediction. His specific questions:

1. **Can we get a per-score accuracy breakdown?** — e.g. what % of alerts scored 1 are actually losses vs. what % scored 5 are winners. This would tell the team which score bands are reliable enough to filter on.
2. **Is the model dynamic?** — i.e. does it update as market conditions change, or is it a fixed model trained once? *(Answer: fixed/static at present; retraining is needed.)*
3. **Can Dias.Works take ownership of retraining and improving the model?** — Vardhan suggested Anand's team can run experiments and try new approaches against the baseline.

Vardhan agreed to check the training notebook to see if a per-score accuracy breakdown was computed.

---

## 3. Proposed AI Confidence Indicator (New Feature Idea — Bhargav)

Bhargav proposed a **second, complementary signal** on top of the ML score — an **AI-based colour indicator** using external LLM/RAG:

- **Purpose:** Supplement the ML score (which is internal/historical) with an **external opinion** using live market context.
- **How it works:** When an alert is published, an LLM (Grok, ChatGPT, or similar) is queried with the alert details and external market information. The LLM's response is used to generate a **traffic-light colour: Red / Orange / Green**.
- **Green** = strong positive signal from external AI. **Red** = negative. **Orange** = uncertain.
- **Key constraint clarified by Bhargav:** The AI colour does **not** interfere with the trading algorithm or the alert itself. It is purely informational — an additional data point shown alongside the alert for the trader to use at their discretion.
- **Use cases Bhargav described:**
  - Trader sees a strong Green + high ML score → may choose to increase their position size.
  - Colour changes rapidly → trader is more alert/prepared to exit earlier.
  - Gives a more informed basis to choose between exit 2 or exit 3 when both are available.

**Vardhan's response:** This looks like a **new feature** in its own right and would need the pros and cons fleshed out before building. He flagged a latency concern — an LLM call inline with an alert could stall the trade. Bhargav clarified the AI colour is async and informational, not blocking the trading flow.

**Anand's clarification (confirmed by Bhargav):**
- ML score = based on **internal** historical data only.
- AI colour = based on **external** data via LLM (market indicators, news, public knowledge).
- The two run in parallel; neither replaces the other.

---

## 4. Open Items / Next Steps

| # | Item | Owner | Notes |
|---|---|---|---|
| 1 | Retrieve per-score accuracy breakdown from training notebook — what % of alerts at each score band (0–5) were correctly predicted. | Vardhan | Check existing training code / Jupyter notebook |
| 2 | Define the AI confidence indicator feature properly — use cases, data sources, LLM choice, latency implications, and how it surfaces to the trader. | Bhargav / Sleek Options | New feature — needs scoping before any development |
| 3 | Agree on a model retraining cadence and ownership for the ML scoring model going forward. | Bhargav + Anand | To be discussed as part of ongoing engagement scope |

---

*Dias.Works | Discussion notes extracted from 26 September 2026 elaboration session.*
