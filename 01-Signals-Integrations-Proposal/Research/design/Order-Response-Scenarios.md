# Order Response Scenarios — BUY & SELL (from Probe Tests)

**Project:** Signals Integration (`#SignalsIntegration`) — Phase 1
**Purpose:** Capture the IBKR order-response JSON for BUY and SELL scenarios **as observed in the POC probe tests**, with context per scenario (what the BUY/SELL was — qty, price, P&L), plus **observed vs possible** scenarios to consider for the response-processing design.
**Account:** `DUT132444` (DEMO, USD, options+stock permitted) — paper, no real money.
**Source runs:** 15-Sep probe outputs (`order-usd-output.txt`, `order-sell-output.txt`, `order-status-output.txt`).
**Note:** POC probes traded **stocks** (SYF, HOOD) to prove order mechanics; production is **options**. Response *shapes* carry over; option orders add contract-resolution detail.

---

## 1. Data elements observed (response fields)

From `GET /iserver/account/orders` (status) and the order POST/reply responses:

| Field | Meaning | Example (observed) |
|---|---|---|
| `order_id` | IBKR order id (submission response) | `1835516928` (SYF buy) |
| `local_order_id` / `cOID` | our client order id (idempotency) | `poc-usd-20260915-...` |
| `order_status` | submission status | `PreSubmitted`, `Submitted` |
| `status` / `order_ccp_status` | working/terminal status (poll) | `PreSubmitted` → `Filled` |
| `sizeAndFills` / `filledQuantity` / `remainingQuantity` | fill progress | `1`, `1.0`, `0.0` |
| `avgPrice` | fill price | `111.99` (HOOD buy), `75.56` (SYF sell) |
| `side` | BUY / SELL | `BUY`, `SELL` |
| `orderDesc` | human description | `Bought 1 HOOD Market, Day` / `Sold 1 SYF Market, Day` |
| `ticker` / `conid` / `listingExchange` / `secType` | instrument | `SYF` / `162231797` / `NYSE` / `STK` |
| `cashCcy` | currency | `USD` |
| reply prompt: `id`, `message`, `messageIds`, `messageOptions` | confirm-loop prompt | `o354`, "…without market data… Are you sure?" |
| positions: `position`, `avgCost`, `mktPrice`, `mktValue`, `realizedPnl`, `unrealizedPnl` | position/P&L | see below |

> **Key:** P&L is **not** authoritative on the order response — read from **positions** (delayed). Order **status** is the source of truth for fill state (positions are eventually-consistent).

---

## 2. BUY scenarios (entry = BUY-to-open)

### 2.1 BUY — accepted while market CLOSED (rests until open)
**Context:** BUY 1 SYF, MKT, DAY (POC used MKT for mechanics; prod = REL/limit). Placed while US market closed → order **accepted but not filled**; filled after open.
- Qty: 1 · Order type: MKT · Submitted price: n/a (market) · Fill: later at open
- Fill (after open): avgPrice ≈ **76.40** · realized P&L: n/a (entry, position opened)

**Submission response (observed):**
```json
[{ "order_id":"1835516928", "local_order_id":"poc-usd-001", "order_status":"PreSubmitted", "encrypt_message":"1" }]
```
**Status poll while closed (observed):**
```json
{ "orders":[{ "orderId":1835516928, "ticker":"SYF", "secType":"STK", "listingExchange":"NYSE",
  "side":"BUY", "cashCcy":"USD", "orderDesc":"Buy 1 SYF Market, Day",
  "sizeAndFills":"0/1", "filledQuantity":0.0, "remainingQuantity":1.0,
  "status":"PreSubmitted", "order_ccp_status":"Submitted" }] }
```
**After market open → Filled (position appears):** position 1, avgCost ≈ 76.40 (SYF).

**Design takeaways:** market-closed → status `PreSubmitted`, fill deferred; must **poll/reconcile after open**; position/fill lag the acceptance.

---

### 2.2 BUY — accepted while market OPEN (fast fill)
**Context:** BUY 1 HOOD, MKT, DAY, market open → **filled within seconds**.
- Qty: 1 · Order type: MKT · Fill: avgPrice **111.99** · realized P&L: n/a (entry)

**Submission response (observed):**
```json
[{ "order_id":"533186142", "local_order_id":"poc-usd-20260915-215221", "order_status":"Submitted", "encrypt_message":"1" }]
```
**Status poll — empty then filled (observed sequence):**
```json
// poll 1 (~2s): not yet visible
{ "orders":[], "snapshot":false }
// poll 2 (~4s): FILLED
{ "orders":[{ "orderId":533186142, "ticker":"HOOD", "secType":"STK", "listingExchange":"NASDAQ.NMS",
  "side":"BUY", "orderDesc":"Bought 1 HOOD Market, Day",
  "sizeAndFills":"1", "filledQuantity":1.0, "remainingQuantity":0.0,
  "status":"Filled", "order_ccp_status":"Filled", "avgPrice":"111.99" }] }
```

**Design takeaways:** open-market submit status is `Submitted` (not `PreSubmitted`); fill is still **async** (empty on first poll → filled on next). **Poll to a terminal state with a timeout**, don't rely on the submit response for the fill.

---

### 2.3 BUY — duplicate cOID (idempotency)
**Context:** re-submitting with the **same `cOID`** was rejected by IBKR.
**Response (observed):**
```json
{ "error":"Order couldn't be submitted: Local order ID=poc-usd-001 is already registered." }
```
**Design takeaways:** `cOID` is a reliable **idempotency key** — map alert→unique cOID; a duplicate is safely rejected (no double order). Use a fresh cOID per legitimate order.

---

## 3. SELL scenarios (exit = SELL-to-close)

### 3.1 SELL — accepted directly, filled (no prompt)
**Context:** SELL 1 SYF (close the earlier BUY), MKT, market open → filled.
- Qty: 1 (capped to held position) · Fill: avgPrice **75.56** · Bought 76.40 → **realized P&L ≈ −1.60** (via positions, after settle)

**Submission response (observed):**
```json
[{ "order_id":"363317726", "local_order_id":"poc-sell-20260915-232436", "order_status":"Submitted", "encrypt_message":"1" }]
```
**Status poll — Filled (observed):**
```json
{ "orders":[{ "orderId":363317726, "ticker":"SYF", "side":"SELL",
  "orderDesc":"Sold 1 SYF Market, Day", "sizeAndFills":"1",
  "filledQuantity":1.0, "remainingQuantity":0.0,
  "status":"Filled", "order_ccp_status":"Filled", "avgPrice":"75.56" }] }
```
**Position after settle (observed):** `position:0.0, avgCost:0.0, realizedPnl:-1.6` (SYF).
**Note:** immediately after the sell, positions still showed SYF=1/pnl=0 (lag) → settled to 0/−1.6 minutes later. **Order status = source of truth; positions eventually-consistent.**

---

### 3.2 SELL — reply/confirm prompt, then filled
**Context:** SELL 1 HOOD → IBKR first returned a **warning prompt** ("submitting an order without market data" — demo lacks md entitlement), auto-confirmed via `/iserver/reply/{id}`, then filled.
- Qty: 1 · Fill: avgPrice **110.09** · Bought 112.99 → **realized P&L ≈ −3.90**

**Submission response — PROMPT (not an order_id) (observed):**
```json
[{ "id":"fcf194a8-e55e-432a-9bb0-b4d4cef622c9",
   "message":["You are submitting an order without market data. We strongly recommend against this as it may result in erroneous and unexpected trades.\nAre you sure you want to submit this order?"],
   "isSuppressed":false, "messageIds":["o354"], "messageOptions":["Yes","No"] }]
```
**Reply → acceptance (observed):**
```json
// POST /iserver/reply/fcf194a8-... {"confirmed":true}
[{ "order_id":"363317727", "local_order_id":"poc-sell-20260915-233201", "order_status":"Submitted", "encrypt_message":"1" }]
```
**Status poll — Filled (observed):** `orderDesc:"Sold 1 HOOD Market, Day", filledQuantity:1, avgPrice:"110.09", status:"Filled"`.
**Position after settle (observed):** `position:0.0, realizedPnl:-3.9` (HOOD).

**Design takeaways:** the submit response may be a **prompt with a reply `id`**, not an `order_id`. The pipeline must **detect prompt-vs-acceptance** and reply (`{"confirmed":true}`), possibly for a **chain** of prompts. This `o354` prompt is tied to **no market-data entitlement** on the demo — may not appear once real-time data is entitled (verify).

---

## 4. Observed scenarios — summary

| # | Scenario | Observed | Key signal |
|---|----------|----------|-----------|
| O1 | BUY accepted, market closed → fills at open | ✅ | `PreSubmitted`, `0/1` |
| O2 | BUY accepted, market open → fast fill | ✅ | `Submitted` → `Filled`, empty-then-filled poll |
| O3 | Duplicate cOID rejected | ✅ | "already registered" error |
| O4 | SELL accepted directly → filled | ✅ | `Filled`, realized P&L via positions |
| O5 | SELL with reply-confirm prompt → filled | ✅ | prompt `o354` + reply loop |
| O6 | Positions/P&L lag after fill (eventually-consistent) | ✅ | status Filled before positions update |
| O7 | Realized P&L only from positions (not order) | ✅ | `realizedPnl` on positions, not order |

---

## 5. Possible scenarios to design for (NOT yet observed)

These weren't produced in the POC (single-leg, funded, small orders) but the response processing must handle them. Maps to the "four IBKR response scenarios" (all-success / request-ok-trade-failed / partial-success / partial-failed).

| # | Scenario | Why it matters | Design handling |
|---|----------|----------------|-----------------|
| P1 | **Rejected — insufficient funds / permission** (Scenario 2) | Seen on the *old* trial account (USD rejection); options need the **options-permission** enabled | Parse error envelope → FAILED + reason; no partial order |
| P2 | **Partial fill** (`sizeAndFills` e.g. `2/3`) | Low-volume options, GTC resting | Persist partial; keep polling; reconcile remaining |
| P3 | **Multi-leg / multiple orders — one leg fails** (Scenario 3) | Future straddles; also batch alerts | PARTIAL status; per-leg results in response |
| P4 | **Partial failed processing** (Scenario 4) | Trickiest — mixed accept/reject | Per-leg error capture; PARTIAL |
| P5 | **Order Cancelled / Inactive** | GTC never fills; user/system cancel; saw `Inactive`/`Pending Submit` on a stuck order | Terminal handling; don't treat as filled |
| P6 | **Chained reply prompts** (>1 confirm) | Size/price warnings can chain | Loop reply until accepted/rejected (cap + timeout) |
| P7 | **REL order not filling** (price moved away) | REL is limit-like; may rest | Reconcile; GTC keeps it working; monitor |
| P8 | **Session dropped mid-flow** | Gateway/OAuth session expiry | Clean FAILED, no half-placed order; re-auth + retry |
| P9 | **Snapshot/P&L returned on SELL** (to verify) | Review-feedback question | Decide whether to consume or ignore (Sleek Options computes P&L) |
| P10 | **conID changed (split/CUSIP)** | Corporate action | Re-resolve conid (if in scope) else fail clearly |
| P11 | **Options-specific fill fields** | Prod is options, not stocks | Confirm option contract fields (strike/right/expiry/multiplier) on fill responses vs the stock probes |

---

## 5a. Mapping — the 4 IBKR response scenarios → Observed / Possible

The four canonical IBKR response scenarios, mapped to the Observed (O1–O7) and Possible (P1–P11) items above. This shows what each scenario looks like from our evidence and what still needs to be designed/verified.

| # | Response scenario | Observed items | Possible items | Evidence status |
|---|-------------------|----------------|----------------|-----------------|
| **1** | **All trades success** (order accepted, fully filled) | O1 (fills at open), O2 (fast fill), O4 (SELL filled), O6 (positions lag), O7 (P&L via positions) | P5 (cancelled/inactive if it never fills), P7 (REL may rest before filling), P11 (option fill fields) | ✅ **Proven** (BUY & SELL, closed & open market) |
| **2** | **Request success / all trades failed** (accepted by API, trade rejected) | O3 (duplicate cOID rejected — request-level reject) | P1 (insufficient funds / permission), P8 (session dropped → clean FAILED), P10 (conID changed → resolve fails) | ⚠️ **Partly** — reject seen (old trial USD reject + dup cOID); not on `DUT132444` |
| **3** | **Request success / partial trade success** (accepted, only part fills) | — (all POC orders qty 1) | P2 (partial fill `2/3`), P7 (REL partially fills / rests) | ❌ **Not observed** — needs qty > 1 / thin liquidity |
| **4** | **Partial failed processing** (multi-order/leg, mixed success & fail) | — | P3 (multi-leg, one fails), P4 (partial failed processing), P6 (chained prompts across a batch) | ❌ **Not observed** — needs multi-leg / batch |

**Cross-cutting (apply to all four):** O5 / P6 (reply-confirm prompts), P9 (snapshot/P&L on SELL — verify) — these affect *how* a response is obtained, not which scenario it is.

---

## 5b. In-scope vs Out-of-scope (derived from the mapped lists)

Splitting the Observed/Possible items by Phase-1 scope, so the response processing builds only what's in scope.

### In scope (Phase 1)
| Item(s) | Covers | Response class |
|---------|--------|----------------|
| O1, O2, O4, O6, O7 | Scenario 1 — happy path BUY/SELL, fills (closed & open market), fill/position capture, P&L via positions | SUCCESS |
| O3, P1, P8 | Scenario 2 — request/trade rejection (dup cOID, insufficient funds/permission, session-not-ready) | FAILED |
| P2 | Scenario 3 — **partial fill** on a single order (relevant at qty 3 / thin option liquidity) | PARTIAL |
| P4 (staged-exit form), P6 | Scenario 4 — **staged exits (exit-1/2/3) as a sequence** where a stage fills/rests/fails; chained reply prompts | PARTIAL |
| O5 | Reply-confirm loop (cross-cutting) | warnings[] |
| P5, P7 | Cancelled/Inactive + REL-resting (terminal-state handling, GTC reconcile) | terminal / reconcile |
| P11 | Options-specific fill fields (prod is options) | field mapping |

### Out of scope (Phase 1) — verify/park
| Item(s) | Covers | Why out of scope |
|---------|--------|------------------|
| P3 (true multi-leg) | Scenario 3/4 via **multi-leg single intent (Straddles)** | Straddles deferred; single-leg orders only in Phase 1 (leg abstraction kept) |
| P9 | Snapshot / P&L returned on SELL | Market-data snapshots out of scope; **verify** then ignore vs consume (Sleek Options computes P&L) |
| P10 | conID change on split / CUSIP | Corporate-action re-resolution may be out of Phase 1 (pending Chandu) — fail clearly if hit |

> **Note:** Scenarios **3 & 4 are only *partially* in scope** for Phase 1 — the **single-order partial fill** (P2) and the **staged-exit sequence** (P4 form) are in scope; the **multi-leg/straddle** form (P3) is out of scope until Straddles are re-enabled. Rejection paths (Scenario 2) and the happy path (Scenario 1) are fully in scope.

---

## 6. Response contract mapping (for the pipeline)

Every alert → one `UtilityResponse` with `status ∈ {SUCCESS, PARTIAL, FAILED}` + `legs[]` + `warnings[]` + `errors[]`:

- **SUCCESS** — all legs `Filled` (O2, O4) or accepted+resting when market closed (O1, treat as accepted-pending per policy).
- **PARTIAL** — some legs filled/accepted, others failed (P3, P4) or partial fill (P2).
- **FAILED** — rejected (P1), session not ready (P8), no legs placed.
- **warnings[]** — reply prompts encountered (O5/P6), market-closed-resting (O1), positions-lag notes.
- **errors[]** — verbatim IBKR error envelope (P1) + our classification.

> Capture per leg: `cOID`, `order_id`, `status`, `side`, `qty`, `avgPrice` (fill), fill timestamp. **Do not** compute realized P&L in the utility — persist fills; Sleek Options computes P&L.

---

*Grounded in 15-Sep probe evidence (SYF/HOOD BUY & SELL). Companion: `Design-Feedback-LeadDeveloper.md`, `Questions-For-Chandu.md`. Probe raw outputs in `Research/probe-scripts/`.*
