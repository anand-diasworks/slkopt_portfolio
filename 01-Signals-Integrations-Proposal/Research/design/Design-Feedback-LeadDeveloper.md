# Design Feedback — Lead Developer (Dinesh)

**Project:** Signals Integration (`#SignalsIntegration`) — Data Sync Layer + IBKR Integration (Phase 1)
**Reviewing:** `Architecture-Code-Design 1.html` (production architecture & code design)
**Against:** confirmed clarifications (SLK-DWI tracker, 18-Sep) + `Design review-feedback.md`
**Date:** [set]
**From:** Design review (Dias Works)

---

## 1. Overall

Strong, well-structured design — the layered .NET 8 architecture, the interface-backed IBKR client (Gateway ↔ OAuth swap), the discrete-field mapping, the idempotent `cOID`, the reply-loop handling, and the "capture fills, not P&L" decision all correctly reflect the confirmed clarifications and the POC learnings. The DB schema and Azure topology are sound and production-appropriate.

The feedback below is about **loose ends and items to hold/confirm before building**, not a rejection of the approach. Several are decisions that belong to Chandu (see companion `Questions-For-Chandu.md`), so where design has "baked in" an answer, we should mark it **provisional** until Chandu confirms.

---

## 2. Compliance check — design vs confirmed requirements

| Requirement (confirmed) | Design reflects it? | Note |
|---|---|---|
| Options only; Primary/Dip entry + staged exits; Straddles deferred | ✅ Yes | Scope section correct |
| Quantity = 3 fixed (Phase 1), multiplier later | ✅ Yes | `QuantityMode=FIXED` |
| TIF = GTC | ✅ Yes | — |
| Price from `alertPrice` / `exitN.price` | ✅ Yes | Used as REL/LMT reference |
| Side = BUY (entry) / SELL (exit); no shorts | ✅ Yes | — |
| Capture fills; Sleek Options computes P&L | ✅ Yes | Aligns with POC (status is source of truth) |
| conID via `secdef/search`, cache | ✅ Yes | Re-resolve on corporate action |
| Idempotency via unique `cOID` | ✅ Yes | Confirmed by POC (duplicate rejected) |
| Reply-confirm loop | ✅ Yes | Confirmed by POC (HOOD sell prompt `o354`) |
| Connectivity: Web API + OAuth; Gateway interim | ✅ Yes | Two-option table is good |
| **OrderType = REL default** | ⚠️ Provisional | REL is a valid *order type* (not a side); it's Shimming's *recommendation*, competing with Chandu's marketable-limit scheme — see §3.1 |
| **strikeDesc: do not parse** | ⚠️ Contested by review feedback | See §3.2 |
| **DB persistence of all alert data** | ⚠️ Needs validation | Source DB already holds alerts — see §3.4 |

Net: the design is **broadly compliant**. The ⚠️ items are where it commits to an answer that is either still under review or contradicted by the 18-Sep review feedback.

---

## 3. Design loose ends (action before/within build)

### 3.1 OrderType = REL is baked in, but it's not a confirmed decision
- **Clarification on REL (validated against the 18-Sep transcript):** **Relative (REL) is an *order type*** — it sits alongside **MKT / LMT / Stop-loss**, not in place of the **side (BUY/SELL)**. Shimming: *"there is another order type called relative, R-E-L."* It applies to **both entries and exits** (a relative BUY places one tick above and auto-adjusts to fill; "can replace your market order"). So **REL is the order type used *for* a BUY (or SELL)** — it does **not** replace the BUY/SELL side. Side remains fixed: entry = BUY, exit = SELL.
- The HTML sets `OrderType=REL` as the default. This is **categorically correct** (REL is a valid order type), but it is still **Shimming's recommendation, subject to research** — not a locked policy. There is also a competing scheme (below).
- **Two candidate schemes on the table:**
  1. **Chandu's snippet** (shared in the WhatsApp group, relayed by Bhargav): entry = **marketable limit (day)**; exit-1/exit-2 = **limit sell**; exit-3 = **aggressive marketable limit**.
  2. **Shimming's recommendation:** **Relative (REL)** across entries and exits (better fills/price than market on options with 10–20% spreads).
- **Feedback:** keep `OrderType` **configurable and provisional** (the interface already supports MKT/LMT/REL — good). Do **not** hardcode REL as if final. The per-entry/exit policy needs to be decided between the two schemes above — **Shimming to advise** (trading expert), **Chandu to confirm** the business rules.
- **Important architectural point from the review:** the integration layer should stay **lightweight and stateless** — it should **not embed trading business rules**. Preferred: **Sleek Options passes the final order type** (or the rule set) rather than us encoding market/limit/REL/stop logic. Raise with Chandu (Q in companion doc). - I will check with Chandu on the business logic part. 
- **Correction to an earlier phrasing:** any note that read "OrderType values (BUY/SELL or REL for BUY)" conflates *side* with *order type* — disregard that framing. The correct statement: **side is BUY/SELL; order type is MKT/LMT/REL/Stop** and is chosen per entry/exit stage.

### 3.2 strikeDesc — "do not parse" is contested; resolve before finalizing the mapper
- The design says never parse `strikeDesc` and read discrete fields only. The **review feedback disagrees for entries**: exits carry a discrete `strikePrice`, but **entry alerts may only carry the strike inside `strikeDesc`** (the price in the symbol-search result). So for entries, the strike might *have* to come from `strikeDesc` (or another entry field) — this is unconfirmed.
- **Feedback:** treat the mapper's strike-sourcing as **open**. Do not finalize "discrete only" until we confirm **where the entry strike actually comes from** (discrete `strikePrice` on entries? or parsed from `strikeDesc`? or the website search field?). This is the single biggest correctness risk in the mapper — a wrong strike = wrong/absent contract.
- Decision needed from Chandu + developer (Vardhan). Until then, design the mapper so strike-sourcing per alert-type is **pluggable**, not hardcoded to discrete-only.

### 3.3 conID caching & corporate-action re-resolve — confirm scope
- Design caches conID and re-resolves on split/CUSIP. Review feedback notes **CUSIP/split handling may be out of scope** for Phase 1.
- **Feedback:** keep the conID **cache** (clear performance win, ~1–2s/lookup per POC/Shimming). But **corporate-action re-resolution logic may be descoped** — confirm with Chandu. If descoped, document the assumption ("conID assumed stable; corporate-action handling is a future item") rather than building it now.

### 3.4 DB persistence vs the existing Sleek Options DB — validate the premise
- The design persists alerts/orders/responses/logs into Azure SQL, and states the source DB is "a single `alert` table (id, payload JSON, created_at)" with 6,513 real alerts.
- **Review feedback flags two things:**
  1. **The source-DB structure is an assumption** — the **DB walkthrough hasn't happened**. Do not present the single-`alert`-table structure as fact until confirmed.
  2. **Do we need to persist all alert data at all?** Sleek Options' DB already holds alerts/exits. Duplicating them may be unnecessary — perhaps just **log the inbound webhook JSON as text** and persist only what the integration adds (orders, responses, IBKR raw logs).
- **Feedback:** mark the inbound-alert-schema section as **assumed/pending DB walkthrough**. Reconsider whether `alerts` needs full persistence or just a webhook-JSON trace + the integration-owned tables. Also a **key architecture question for Chandu:** integrate with the Sleek Options prod DB, or keep a **separate integration DB and implement sync later**? (Companion doc.)

### 3.5 Reply-loop performance
- Review feedback: the reply/confirm loop adds round-trips at ~1–2s each. With a confirm prompt (as seen in the POC HOOD sell), a single order can be submit → prompt → reply → status, i.e. multiple sequential calls.
- **Feedback:** account for this in the latency budget and the async design. Consider: does every order prompt, or only some (the POC BUY orders did **not** prompt; the "no market data" sell **did**)? Understand the trigger so the loop isn't a fixed cost on every order. Tie into the "poll to terminal state with timeout" pattern (not fixed retries).

### 3.6 Logging of factual JSONs — where exactly?
- Review feedback asks where the **IBKR request (code-prepared)** and **IBKR response (as-is)** JSONs are logged — App Insights vs DB.
- The design does cover this (`ibkr_log.request_body/response_body` verbatim + App Insights structured logs). **Feedback:** confirm the split explicitly — recommendation: **verbatim raw request/response → DB (`ibkr_log`)** for audit/replay; **structured/correlated events → App Insights** for ops. Avoid storing large raw bodies only in App Insights (cost/retention). This looks right in the design; just make it explicit.

### 3.7 EST/EDT changeover — add to the design
- Review feedback (correctly) raises the **EST↔EDT 1-hour DST changeover** as a design consideration (this matches the POC finding C6.5). The current design mentions "TIF/time zone (pending client)" but doesn't address DST for market-hours logic.
- **Feedback:** even with TIF=GTC, market-open reconciliation and any time-based logic must derive US market hours from the **US Eastern zone with DST awareness** (don't hardcode a UTC offset) and account for US holidays. Ask how Sleek Options prod handles it today (Chandu). Add explicitly to the ops section.

### 3.8 cOID format
- Design uses `cOID = {alert_id}-{leg}-{HHmmss}`. Review feedback asks: is cOID a GUID?
- **Feedback:** the composite (alert_id + leg + time) is actually **better than a raw GUID** for idempotency and traceability (it's meaningful and deterministic-ish). Just confirm: (a) it stays unique across retries/replays, and (b) length fits the IBKR `cOID` limit and the `orders.c_oid VARCHAR(72)` column. Confirm the intended dedupe policy vs alert replay (Q for Chandu/dev).

### 3.9 Straddles — parked, keep the seam
- Correctly deferred. Design says "one row per alert leg (a straddle would be 2 rows)". **Feedback:** good — keep the multi-leg seam in the model/mapper so re-enabling straddles later doesn't need a schema change. No action now beyond preserving the leg abstraction.

### 3.10 SELL market-data prompt (from POC) — design for it
- POC observed: a SELL returned the **"submitting an order without market data"** prompt (`o354`) because the demo lacks market-data entitlement. Review feedback asks whether a SELL brings back snapshot/PnL data by itself.
- **Feedback:** the reply-loop must handle this specific prompt (auto-confirm), and the design should note that **this prompt may disappear once real-time market data is entitled** — so don't build logic that assumes the prompt always appears. Verify against a market-data-entitled account later.

---

## 4. Items already good (keep as-is)
- Interface-backed `IIbkrClient` (A↔B swap) — clean, keep it.
- Idempotent `cOID` — proven by POC.
- Reply-loop auto-confirm — proven by POC.
- "Capture fills, not P&L" — aligns with Shimming + POC.
- conID cache — clear perf win.
- Verbatim raw IBKR logging for audit — excellent for support/replay.
- Response contract `SUCCESS / PARTIAL / FAILED` + warnings/errors — good, maps to the four IBKR response scenarios.
- Safety guard (refuse non-paper unless config-gated) — keep for prod cutover.

---

## 5. Suggested next steps for the dev
1. Mark **OrderType (REL)**, **strikeDesc parsing**, **DB persistence scope**, and **conID re-resolve** as **provisional/pending confirmation** in the design (don't hardcode as final).
2. Keep the **mapper's strike-sourcing pluggable** per alert type until entry-strike source is confirmed.
3. Keep **business rules out** of the integration layer — expect order-type as an input where possible (pending Sleek Options).
4. Add **EST/EDT DST-aware** market-hours handling to the ops/design section.
5. Await the **DB walkthrough** before finalizing the persistence model / inbound schema claims.
6. Continue building the parts that are confirmed (pipeline, cOID, reply-loop, conID cache, fills capture, response contract).
7. Indicate configurability if possible for any unconfirmed items such as REL so that when it is confirmed Sleek Options can just pass the desired value.

> Open decisions for the client are consolidated in `Questions-For-Chandu.md`. Observed order-response data & scenarios (to drive response processing design) are in `Order-Response-Scenarios.md`.
