# Alert → IBKR Request Mapping — Analysis

**Project:** Signals Integration (`#SignalsIntegration`)
**Scope item:** In-Scope #4 (IBKR API Client) + #2/#3 (Data Sync Layer / DataMapper)
**Input:** Sample upstream alerts — `Research/data/Alert.JSon` (compiled internally from client-shared alert samples; not a client-provided file)
**Reference:** `Research/learning/US_Trading_Alerts_Guide.md`
**Date:** 4 September 2026
**Status:** Analysis / open questions for SME deep-dive

---

## 1. Question Being Answered

> In an auto-trading scenario, does a single upstream alert map **entirely** to one IBKR request, or should each be a **separate** request?

**Short answer:** **No — one alert does not map cleanly to one IBKR order.** An alert is a *trading intent* about an **options** position; an IBKR order needs a *precisely resolved option contract* (`conid`) plus order parameters the alert does not carry. Some alert types expand into **multiple IBKR requests** (e.g. a straddle = 2 legs; a staged exit = potentially several orders). So the mapping is **one alert → one-or-more IBKR requests, preceded by a contract-resolution sequence** — not a 1:1 field copy.

---

## 2. What the Sample Contains

Five alert shapes are present. All are **options** (calls/puts/straddles), not plain stock.

| # | Alert (label) | alertType | symbol | optionType | Key fields | Notes |
|---|---------------|-----------|--------|-----------|-----------|-------|
| 1 | Primary Alert | entryAlert | SYF | Calls | `strikeDesc`, `alertPrice`, `expiryDate`, `riskLevel:Primary` | Standalone entry |
| 2 | Primary Alert (Straddle) | entryAlert | SYF | Straddles | + `parent_id` → #1 | Linked to #1; straddle = call + put |
| 3 | Dip-Alert | entryAlert | HOOD | Calls | `riskLevel:Dip-70`, `parent_id` | Secondary entry after pullback; parent not in sample |
| 4 | Exit-1 | exitAlert | CCJ | Puts | `strikePrice`, `exit1{price,date,reason}` | Staged partial exit (stage 1) |
| 5 | Exit-3 | exitAlert | ENPH | Puts | `strikePrice`, `exit3{...}`, `exit1Triggered`, `exit2Triggered` | Emergency exit; prior stages already fired |

### Structural observations
- Two different shapes for the option strike: entries use **`strikeDesc`** (free text, e.g. `"Dec-19 75 Calls P"`); exits use a discrete **`strikePrice`** (e.g. `"120.000"`). **Inconsistent schema between entry and exit.**
- **`parent_id`** links related alerts (straddle leg → primary; dip → its primary). Correlation is required, not optional.
- Exits are **staged** (`exit1` / `exit2` / `exit3`) with `exitNTriggered` booleans — implying a position is closed in tranches, not all at once.
- `alertType` is the primary discriminator (`entryAlert` vs `exitAlert`); `riskLevel` (`Primary`, `Dip-70`) sub-classifies entries.

---

## 3. What IBKR Needs (and the Alert Does Not Provide)

To place an **option** order, IBKR requires a fully-resolved option contract plus order params. Resolving an option is a **multi-step lookup**, not a single field.

**IBKR option order (conceptual):**
```
conid (specific option contract) + side (BUY/SELL) + quantity + orderType (MKT/LMT) + price + tif + account
```

**Resolving the option `conid`** typically requires: `secdef/search` (underlying) → `secdef/strikes` (strikes for an expiry month) → `secdef/info` (the exact option by strike + right + expiry). *(Rephrased from IBKR docs for licensing compliance; confirm at build.)*

### Field-by-field: alert vs IBKR need

| IBKR needs | From alert? | Gap / transformation |
|-----------|-------------|----------------------|
| Underlying symbol | ✅ `symbol` | Direct |
| Option right (Call/Put) | ⚠️ `optionType` | `Calls`/`Puts` → `C`/`P`; **`Straddles` is not a single right** (expands to a call + a put) |
| Strike price | ⚠️ `strikeDesc` (entries) / `strikePrice` (exits) | Entry strike is embedded in free text (`"Dec-19 75 Calls P"`) — must be **parsed**; exit provides a clean number. Schemas differ. |
| Expiry | ✅ `expiryDate` | Direct (format check vs IBKR expected) |
| Specific option `conid` | ❌ absent | Must be **derived** via IBKR contract-resolution sequence |
| Side (BUY/SELL) | ❌ absent | **Inferred** from `alertType` (entry→BUY-to-open, exit→SELL-to-close) — an assumption to confirm |
| Quantity / position size | ❌ absent | **Not in the alert.** Requires a position-sizing rule (capital, risk %, fixed lots) — external policy |
| Order type (MKT/LMT) | ❌ absent | **Not specified.** `alertPrice`/`exit.price` could seed a limit, or use market — policy decision |
| Limit price | ⚠️ `alertPrice` / `exit.price` | Present but semantics unclear (reference vs. execution limit) |
| tif (DAY/GTC) | ❌ absent | Policy decision |
| Account | ❌ absent | System config (the funded IBKR account) |

**`strikeDesc` anomaly:** in the sample, `"Dec-19 75 Calls P"` pairs `optionType:"Calls"` with a trailing `P`. The trailing `C`/`P` and the `optionType` field **disagree** in some records (e.g. #2 has `optionType:"Straddles"` with `strikeDesc "...Calls C"`). This ambiguity must be resolved with the SME — a wrong right on an option order is a material error.

### 3.1 Mapping Feasibility &amp; Confidence (from the sample)

Can the IBKR fields actually be populated from the sample JSON, and how accurate is each mapped value? Worked below on one entry and one exit.

**Worked example — Entry (Alert #1, SYF)**

| IBKR field | Mapped value from sample | Confidence | Why |
|-----------|--------------------------|-----------|-----|
| Underlying symbol | `SYF` | **High (~95%)** | Direct field; only risk is symbol/exchange ambiguity |
| Expiry | `20251219` | **High (~90%)** | Clean ISO; reformat to IBKR form |
| Strike | `75` (parsed from `strikeDesc`) | **Medium (~70%)** | Requires text parsing; fragile if format varies |
| Right (C/P) | **CONFLICT** — `optionType:"Calls"` vs trailing `P` in `strikeDesc` | **Low (~40%)** | Sources disagree; not resolvable from data alone |
| Side | `BUY` (from `entryAlert`) | **Medium (~75%)** | Reasonable inference, not stated |
| Quantity | — | **None (0%)** | Absent; needs sizing policy |
| Order type / tif / limit | partial (`alertPrice` present) | **Low (~30%)** | Price present, semantics unknown; MKT vs LMT not stated |
| Option `conid` | — | **N/A (derived)** | Resolved via IBKR lookups; depends on strike+right+expiry being correct |

**Worked example — Exit (Alert #4, CCJ)**

| IBKR field | Mapped value | Confidence | Why |
|-----------|-------------|-----------|-----|
| Symbol | `CCJ` | **High (~95%)** | Direct |
| Expiry | `20260313` | **High (~90%)** | Clean |
| Strike | `120` | **High (~90%)** | Discrete `strikePrice` field — no parsing needed |
| Right | `P` (from `optionType:"Puts"`) | **High (~90%)** | No competing `strikeDesc` — no conflict |
| Side | `SELL`-to-close (from `exitAlert`) | **Medium (~75%)** | Inference |
| Quantity to close | — | **None (0%)** | Not present; staged exits need tracked remaining qty |
| Target position (`conid`) | — | **N/A (state)** | Must match an open position, not resolved fresh |

**Overall auto-map accuracy (of the fields present):**

| Scope | Accuracy | Limiting factor |
|-------|----------|-----------------|
| Exit alerts | ~70&ndash;75% | Blocker is quantity/state, not field quality |
| Entry alerts | ~55&ndash;60% | Dragged down by the right-field conflict + free-text strike parsing |
| A **fully submittable** order (all IBKR-required fields) | **~0% today** | Quantity, side-policy, order-type and option `conid` all missing/unresolved regardless of parse quality |

> **Key insight:** accuracy is limited not by parsing ability but by the **alert's completeness** and one **data-integrity conflict** (the option right). Even at 100% parse accuracy, an order cannot be placed without policy fields (sizing, order type) and contract resolution.

> **Prerequisite — Defined ingest schema (semantic, versioned).** A client-provided, versioned interface schema at the **semantic level** — structural types/enums **plus** documented field meanings (authoritative option-right source, side convention, price semantics, strike/expiry formats, straddle-leg and staged-exit representation) — is required to raise mapping confidence. This resolves the schema/quality gaps (§6.B) and lifts entry-alert auto-map confidence from ~55% to ~90%+. It does **not** by itself resolve the data-policy gaps (§6.A — sizing, order type) or the state/correlation gaps (§6.C — position tracking, staged-exit quantity), which need business rules and stateful tracking regardless of schema.
>
> **Required schema level:** semantic interface contract (not merely structural). Structural-only (field names/types) would still leave the option-right conflict unresolved; behavioural guarantees (e.g. `parent_id` always present, entry-before-exit ordering, `alert_id` idempotency) are the ideal next level and tie into the state gaps.

### 3.2 Two Avenues to Close the Data Gaps (both explored in Discovery)

The missing/ambiguous fields can be closed via two complementary avenues; Discovery should evaluate both and decide per field:

1. **Client-side — defined ingest schema (primary).** The client supplies the missing values in the payload under a defined semantic schema (quantity, side, order type, tif, etc.). This is the recommended and most controllable route.
2. **IBKR-side — tolerance for missing/default values (to explore in Discovery).** Determine whether IBKR (or the account configuration) accepts a **default** for a missing field rather than rejecting the order. For example: *if quantity is absent, does IBKR accommodate a default (e.g. 1) to avoid a failure, or is quantity strictly required?*

> **Discovery task:** for **each** missing/ambiguous field (quantity, side, order type, tif, and the option-right ambiguity), test IBKR's behaviour: **required vs optional vs defaulted**. Where IBKR enforces a value, the ingest schema must supply it; where IBKR tolerates a safe default, that default may be used deliberately. This is validated live against the API — not assumed.
>
> **Caution:** core order fields (quantity, side, contract) are typically **required** by IBKR and rejected if absent (trading on an assumed value is risky). Any default must be a **deliberate, documented decision** (client-approved), not silent behaviour. The realistic expectation is that most gaps are closed by the schema, with defaults used only where IBKR explicitly supports them and the client agrees.

---

## 4. Does One Alert Map to One IBKR Request?

**It depends on the alert type. Summary:**

| Alert type | Maps to | Requests |
|-----------|---------|----------|
| Primary / Dip entry (single Call or Put) | 1 contract-resolution sequence **+ 1 order** | Resolution (multi-call) + 1 order (which may itself return a reply/confirm prompt) |
| Straddle entry | **2 legs** (a call **and** a put) | Either 2 separate orders, or 1 multi-leg/combo order — **design decision** |
| Staged exit (`exit1/2/3`) | 1 order **per triggered stage** on the existing position | Potentially multiple SELL orders over time; must target the **held position/qty**, not re-open |

**Therefore:** an alert is **not** a drop-in IBKR request. Each alert triggers:
1. **Contract resolution** (1–3 IBKR lookup calls) to get the option `conid`.
2. **Order construction** using policy-supplied fields (side, quantity, order type, tif) the alert lacks.
3. **One or more order submissions** (single, multi-leg for straddle, or staged for exits), each possibly needing a **reply/confirmation** follow-up (per the IBKR probe findings).

---

## 5. Auto-Trading Considerations (Entry vs Exit)

- **Entry alerts** open a position → BUY-to-open the resolved option. Needs position sizing + order-type policy.
- **Exit alerts** close an existing position → SELL-to-close. **Requires prior state:** which position, opened by which entry alert, and how much remains after earlier staged exits. This implies the system must **track open positions and correlate exits to entries** (via `parent_id` / `alert_id` lineage) — it cannot treat an exit as a standalone order.
- **Straddles** need both legs handled atomically (or with defined behaviour if one leg fills and the other doesn't) — ties directly to Response Scenario 3/4 (partial success).
- **Staged exits** (`exit1Triggered`, `exit2Triggered`) mean the integration must know how much of the position was already closed to size the next exit correctly.

---

## 6. Gaps to Use This Alert to Trigger IBKR

### A. Data gaps (fields the alert lacks for a valid order)
1. **Position size / quantity** — not present; needs a sizing policy.
2. **Side (BUY/SELL)** — inferred from `alertType`; must be confirmed (esp. open vs close semantics).
3. **Order type + limit/market + tif** — not specified; policy needed.
4. **Specific option `conid`** — must be resolved via IBKR lookups; not in the alert.
5. **Account** — system configuration.

### B. Schema / quality gaps
6. **Entry vs exit schema differ** — `strikeDesc` (free text) vs `strikePrice` (number). DataMapper needs two parse paths.
7. **`strikeDesc` parsing** — free-form (`"Dec-19 75 Calls P"`): must extract expiry, strike, right reliably.
8. **`optionType` vs `strikeDesc` right mismatch** — contradictory in samples; needs SME clarification (data-integrity risk).
9. **`Straddles` expansion** — one alert → two contracts (call + put); the mapper must fan out.
10. **Date/number formats** — `alertPrice` numeric vs `strikePrice` string; `expiryDate` format vs IBKR expectation — normalize.

### C. State / correlation gaps
11. **Position tracking** — exits require knowing the open position and remaining quantity (staged exits).
12. **Parent/child correlation** — `parent_id` links straddle legs and dip-to-primary; needs a correlation store.
13. **Idempotency** — `alert_id` should map to a client order id (`cOID`) to avoid duplicate orders on retries.

### D. Auto-trading policy gaps (business rules, not data)
14. **Sizing rules, max exposure, per-symbol limits.**
15. **Entry filters** — does every alert trade, or only certain `riskLevel`s?
16. **Straddle leg-failure handling** (partial fill).
17. **Exit reconciliation** — what if the tracked position ≠ IBKR position.

---

## 7. Implications for the Build

- The **DataMapper is non-trivial** — it parses two schemas, resolves option contracts via IBKR lookups, expands straddles, and applies policy fields the alert lacks. This is more than field renaming.
- **State is required** — a position/correlation store is needed for exits and staged exits; the pipeline is **not stateless** in an auto-trading scenario.
- **The four Response Scenarios now have concrete drivers:** straddle leg partial fill (Scenario 3), staged/partial exits (Scenario 4).
- Reinforces the earlier IBKR research finding that order submission is **multi-step** (resolve → submit → reply/confirm), now compounded by **option-contract resolution** and **multi-leg/staged** expansion.

---

## 8. Open Questions for the SME Deep-Dive

1. Confirm side semantics: entry = BUY-to-open, exit = SELL-to-close? Any short/write cases?
2. Where does **position size** come from (fixed lots, % capital, per-alert)?
3. **Order type policy:** market vs limit; is `alertPrice`/`exit.price` an execution limit or just reference?
4. Resolve the **`optionType` vs `strikeDesc` right** discrepancy — which field is authoritative?
5. How is **`strikeDesc`** guaranteed to be parseable (any formal grammar / fixed format)?
6. **Straddle:** two independent orders or a combo? Behaviour if one leg fails?
7. **Staged exits:** what proportion does each stage close? How is remaining quantity known?
8. Does **every** alert auto-trade, or are there filters (riskLevel, symbol allow-list, market hours)?
9. Is the **parent** of a dip/straddle always previously received (for correlation)?
10. Required **idempotency / dedupe** behaviour on repeated `alert_id`.
11. Can the client provide a **defined, versioned ingest schema at the semantic level** (types/enums + authoritative field meanings — option right, side, price semantics, strike/expiry formats, straddle-leg and staged-exit representation)? This is the single biggest lever on mapping accuracy.
12. For each missing/ambiguous field, does **IBKR accept a default or is the field strictly required** (e.g. if quantity is absent, does IBKR accommodate a default such as 1, or reject the order)? To be tested live in Discovery for every missing item, and any default confirmed as a deliberate, client-approved decision.

---

## 9. Bottom Line

A single upstream alert **does not map one-to-one to a single IBKR request.** Each alert requires (a) an **option contract-resolution sequence**, (b) **enrichment** with order parameters the alert does not carry (quantity, side, order type, tif, account), and (c) potentially **multiple order submissions** (straddle legs; staged exits) — with **stateful position/parent correlation** for exits. The alert is a *trading intent*, and the Data Sync Layer / DataMapper must translate that intent into one or more fully-specified IBKR orders under a set of auto-trading policies still to be confirmed with the SME.
