# Questions for Chandu — Signals Integration Design

**Project:** Signals Integration (`#SignalsIntegration`) — Phase 1
**Purpose:** Open decisions and confirmations needed from Chandu (Sleek Options) to finalize the integration design. Consolidated from the design review and the 18-Sep review feedback.
**Date:** [set]
**Raised by:** Dias Works

> These are the items that need **Chandu's** decision or confirmation (business/scope/data ownership). Developer-payload field questions go to Vardhan separately; IBKR mechanics we handle ourselves.

---

## A. Order execution / business rules

**A1. OrderType policy — who owns the rule?**
Bhargav mentioned there are business rules for when to use MKT / LMT / REL / Stop-loss. To keep the integration layer **lightweight and stateless**, we'd prefer **not** to embed trading business logic.
- Can the **Sleek Options alert pass the final order type to use** (per entry/exit) as a value, rather than us deriving it?
- If not passed in the alert, what is the exact rule per stage? (e.g. entry = marketable-limit; exit-1/2 = limit; exit-3 = aggressive marketable-limit; or Relative across the board per Shimming.)
- Is **Relative (REL)** the agreed direction, or is it still under research?

**A2. Staged-exit quantity**
For the 3/1/1/1 pattern — does each exit stage (exit-1/2/3) close a **portion** (1 of the 3) or the **full remaining** position? Confirm so SELL quantity per stage is correct and we don't over/under-sell.

**A3. Quantity roadmap**
Confirmed: hardcode 3 for Phase 1. When multiplier scaling (6, 12, …) arrives via the UI — is that Phase 2, and will the **quantity then arrive in the alert/API**, or stay a UI-config the integration reads?

---

## B. Alert data / mapping

**B1. Entry strike source (important)**
Exits carry a discrete `strikePrice`. For **entry** alerts, does the strike come from a discrete field too, or is it only inside `strikeDesc` (the price in the symbol-search result)? This determines whether the mapper must read `strikeDesc` for entries (contradicts the "never parse" rule). Please confirm the authoritative **entry strike** source.

**B2. strikeDesc relevance**
Is `strikeDesc` purely a display label, or does any part of it need interpretation for entries (per the 18-Sep discussion, the Sleek Options website data needs interpretation)? Confirm we can rely on discrete fields, or specify what must be read from the description.

**B3. P&L scope for response processing/persistence**
What should be **in scope** for response processing/persistence regarding P&L? Confirmed that Sleek Options computes P&L from captured fills — so should the integration persist realized/unrealized P&L at all, or only capture buy/sell fill prices + timestamps and leave all P&L to Sleek Options?

---

## C. Data / database ownership

**C1. Integration DB — integrate or separate?**
Should the integration-layer database **integrate with the Sleek Options production DB**, or is it preferred to keep it **separate and sync later**? This drives the whole persistence design.

**C2. Do we persist alert data at all?**
The Sleek Options DB already holds alerts and exits. Is it necessary to persist all alert data again in the integration DB, or is it enough to **log the inbound webhook JSON as text** and persist only integration-owned data (orders, responses, IBKR raw logs)?

**C3. Source DB structure (pending walkthrough)**
We've assumed the source has a single `alert` table (`id`, `payload` JSON, `created_at`) with ~6,513 alerts. This is **not yet confirmed** — the **DB walkthrough hasn't happened**. Can the developer (Vardhan) provide the DB walkthrough so we validate this rather than assume?

---

## D. Operational / environment

**D1. EST/EDT (DST) handling in Sleek Options today**
Even with TIF=GTC, market-hours logic (reconcile at open, any time-based handling) must be DST-aware (EST↔EDT 1-hour changeover). **How is this handled currently in Sleek Options prod?** We'll mirror the approach.

**D2. Alert replay / idempotency policy**
Will the production feed ever re-send the same `alert_id`? Should a repeat be **ignored** or **re-processed**? (Our unique `cOID` already blocks duplicate orders, but we want the intended policy.)

**D3. conID corporate-action handling — in or out of scope?**
Is handling contract-ID changes on **stock split / ETF CUSIP change** in scope for Phase 1, or can we assume conID stability and defer corporate-action re-resolution to later? (We keep the conID cache either way.)

---

## E. Access / expectations (action items)

**E1. Alert schema** — please share the **defined alert schema** (authoritative field set). [Owner: Chandu]

**E2. Database walkthrough** — can **Vardhan (developer)** provide a DB walkthrough? [Owner: Chandu to arrange]

**E3. Exit/response expectations** — what are the expectations from an IBKR order transaction, especially **exits**? Once a trade is executed, **what data is expected back** in the response to Sleek Options?

**E4. Website access** — Sleek Options website (production) access **in the name of Prasanna** (action item from the clarifications meeting) — to view alert fields directly.

---

## F. Out-of-scope confirmations (please confirm)
- **Short / sell-to-open** — out of scope for Phase 1. ✅ (confirm)
- **Straddles** — deferred/parked. ✅ (confirm)
- **Market-data snapshots / history reads** as standalone requests — out of scope. ✅ (confirm) — but note: we need to verify whether a **SELL response returns snapshot/P&L data by itself** (observed a "no market data" prompt in testing).

---

*Companion docs: `Design-Feedback-LeadDeveloper.md` (design compliance + loose ends), `Order-Response-Scenarios.md` (observed BUY/SELL responses & scenarios). Developer-payload field questions are tracked separately for Vardhan.*
