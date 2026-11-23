Alert to IBKR Mapping — Developer Review

Project: Signals Integration
Component: Data Sync Layer / DataMapper and IBKR API Client
Audience: Development team (internal review)
Input: Sample upstream alerts (compiled internally from client-shared alert samples)
Status: Analysis / open questions for SME deep-dive
Date: 4 September 2026


1. Purpose

This is an internal developer review of how upstream alerts translate into IBKR orders in an auto-trading scenario. It answers a single question — does one alert map to one IBKR request? — and captures the engineering gaps, mapping feasibility, and open questions for the SME deep-dive.


2. Question Being Answered

In an auto-trading scenario, does a single upstream alert map entirely to one IBKR request, or should each be a separate request?

Short answer: No. An alert is a trading intent about an options position. An IBKR order needs a precisely resolved option contract (conid) plus order parameters the alert does not carry. Some alert types expand into multiple IBKR requests (a straddle is two legs; a staged exit is several orders). So the mapping is: one alert to one-or-more IBKR requests, preceded by a contract-resolution sequence — not a one-to-one field copy.


3. What the Sample Contains

Five alert shapes are present. All are options (calls / puts / straddles), not plain stock.

| # | Alert | alertType | symbol | optionType | Key fields | Notes |
|---|-------|-----------|--------|-----------|-----------|-------|
| 1 | Primary Alert | entryAlert | SYF | Calls | strikeDesc, alertPrice, expiryDate | Standalone entry |
| 2 | Primary (Straddle) | entryAlert | SYF | Straddles | + parent_id to #1 | Straddle = call + put |
| 3 | Dip-Alert | entryAlert | HOOD | Calls | riskLevel: Dip-70, parent_id | Secondary entry; parent not in sample |
| 4 | Exit-1 | exitAlert | CCJ | Puts | strikePrice, exit1{price,date,reason} | Staged partial exit (stage 1) |
| 5 | Exit-3 | exitAlert | ENPH | Puts | exit3{...}, exit1Triggered, exit2Triggered | Emergency exit; prior stages fired |

Structural observations
- Entries use free-text strikeDesc (e.g. "Dec-19 75 Calls P"); exits use a discrete strikePrice (e.g. "120.000"). Schema differs between entry and exit.
- parent_id links related alerts (straddle leg to primary; dip to primary). Correlation is required.
- Exits are staged (exit1/2/3) with exitNTriggered booleans — positions close in tranches.
- alertType is the primary discriminator; riskLevel (Primary, Dip-70) sub-classifies entries.


4. What IBKR Needs (and the Alert Does Not Provide)

To place an option order, IBKR requires a fully-resolved option contract plus order parameters. Resolving an option is a multi-step lookup, not a single field:

  conid (specific option contract) + side (BUY/SELL) + quantity + orderType (MKT/LMT) + price + tif + account

Resolving the option conid typically requires: secdef/search (underlying) -> secdef/strikes (strikes for an expiry) -> secdef/info (exact option by strike + right + expiry). Confirm against the live gateway at build time.

Field-by-field: alert vs IBKR need

| IBKR needs | From alert? | Gap / transformation |
|-----------|-------------|----------------------|
| Underlying symbol | Yes | Direct (symbol) |
| Option right (Call/Put) | Partial | Calls/Puts to C/P; Straddles is not a single right (expands to call + put) |
| Strike price | Partial | strikeDesc (entries, free text — must be parsed) vs strikePrice (exits, clean number). Schemas differ. |
| Expiry | Yes | expiryDate — check format vs IBKR |
| Specific option conid | No | Must be derived via IBKR contract-resolution sequence |
| Side (BUY/SELL) | No | Inferred from alertType (entry->BUY-to-open, exit->SELL-to-close) — confirm |
| Quantity / position size | No | Not in alert — needs a sizing policy (capital, risk %, fixed lots) |
| Order type (MKT/LMT) | No | Not specified — policy decision |
| Limit price | Partial | alertPrice/exit.price present, but semantics unclear (reference vs execution limit) |
| tif (DAY/GTC) | No | Policy decision |
| Account | No | System config (funded IBKR account) |

Right-field anomaly (data-integrity risk): in the sample, optionType and the trailing C/P in strikeDesc disagree in some records (e.g. #2: optionType "Straddles" with strikeDesc "...Calls C"). A wrong option right is a material trading error — resolve with the SME which field is authoritative.


5. Mapping Feasibility and Confidence (from the sample)

Can the IBKR fields actually be populated from the sample JSON, and how accurate is each mapped value? Worked below on one entry and one exit.

Worked example — Entry (Alert #1, SYF)

| IBKR field | Mapped value from sample | Confidence | Why |
|-----------|--------------------------|-----------|-----|
| Underlying symbol | SYF | High ~95% | Direct field; only risk is symbol/exchange ambiguity |
| Expiry | 20251219 | High ~90% | Clean ISO; reformat to IBKR form |
| Strike | 75 (parsed from strikeDesc) | Medium ~70% | Requires text parsing; fragile if format varies |
| Right (C/P) | CONFLICT — optionType "Calls" vs trailing P | Low ~40% | Sources disagree; not resolvable from data alone |
| Side | BUY (from entryAlert) | Medium ~75% | Reasonable inference, not stated |
| Quantity | — | None 0% | Absent; needs sizing policy |
| Order type / tif / limit | partial (alertPrice present) | Low ~30% | Price present, semantics unknown; MKT vs LMT not stated |
| Option conid | — | N/A (derived) | Resolved via IBKR lookups; depends on strike+right+expiry |

Worked example — Exit (Alert #4, CCJ)

| IBKR field | Mapped value | Confidence | Why |
|-----------|-------------|-----------|-----|
| Symbol | CCJ | High ~95% | Direct |
| Expiry | 20260313 | High ~90% | Clean |
| Strike | 120 | High ~90% | Discrete strikePrice field — no parsing |
| Right | P (from optionType "Puts") | High ~90% | No competing strikeDesc — no conflict |
| Side | SELL-to-close (from exitAlert) | Medium ~75% | Inference |
| Quantity to close | — | None 0% | Not present; staged exits need tracked remaining qty |
| Target position (conid) | — | N/A (state) | Must match an open position, not resolved fresh |

Overall auto-map accuracy (of the fields present)

| Scope | Accuracy | Limiting factor |
|-------|----------|-----------------|
| Exit alerts | ~70–75% | Blocker is quantity/state, not field quality |
| Entry alerts | ~55–60% | Right-field conflict + free-text strike parsing |
| A fully submittable order (all IBKR-required fields) | ~0% today | Quantity, side-policy, order-type and option conid all missing/unresolved |

Key insight: accuracy is limited not by parsing ability but by the alert's completeness and one data-integrity conflict (the option right). Even at 100% parse accuracy, an order cannot be placed without policy fields (sizing, order type) and contract resolution.

Prerequisite — defined ingest schema (semantic, versioned): a client-provided, versioned interface schema at the semantic level — structural types/enums plus documented field meanings (authoritative option-right source, side convention, price semantics, strike/expiry formats, straddle-leg and staged-exit representation) — is required to raise mapping confidence. It resolves the schema/quality gaps and lifts entry-alert auto-map confidence from ~55% to ~90%+. It does not by itself resolve the data-policy gaps (sizing, order type) or the state/correlation gaps (position tracking, staged-exit quantity), which need business rules and stateful tracking regardless of schema. Required level: a semantic interface contract, not merely structural.


6. Does One Alert Map to One IBKR Request?

| Alert type | Maps to | Requests |
|-----------|---------|----------|
| Primary / Dip entry (single Call or Put) | 1 contract-resolution sequence + 1 order | Resolution (multi-call) + 1 order (may return a reply/confirm prompt) |
| Straddle entry | 2 legs (call and put) | 2 separate orders, or 1 multi-leg/combo — design decision |
| Staged exit (exit1/2/3) | 1 order per triggered stage on the held position | Potentially multiple SELL orders over time; targets the held qty, not a re-open |

Therefore each alert triggers: (1) contract resolution (1–3 lookups), (2) order construction with policy-supplied fields the alert lacks, (3) one or more submissions (single, straddle legs, or staged exits) — each possibly needing a reply/confirmation per the earlier IBKR probe.


7. Auto-Trading Considerations (Entry vs Exit)

- Entry alerts open a position (BUY-to-open) — need sizing + order-type policy.
- Exit alerts close an existing position (SELL-to-close) — require prior state: which position, opened by which entry, and remaining quantity after earlier staged exits. Exits cannot be treated as standalone orders.
- Straddles need both legs handled atomically (or defined behaviour if one fills and the other does not) — ties to Response Scenario 3/4 (partial success).
- Staged exits (exitNTriggered) mean the system must know how much was already closed to size the next exit.


8. Gaps to Use This Alert to Trigger IBKR

A. Data gaps (fields for a valid order)
1. Position size / quantity — needs a sizing policy.
2. Side (BUY/SELL) — inferred; confirm open vs close semantics.
3. Order type + limit/market + tif — policy needed.
4. Specific option conid — resolved via IBKR lookups.
5. Account — system configuration.

B. Schema / quality gaps
6. Entry vs exit schema differ (strikeDesc vs strikePrice) — two parse paths.
7. strikeDesc free-text parsing (extract expiry, strike, right reliably).
8. optionType vs strikeDesc right mismatch — SME clarification (data-integrity risk).
9. Straddles expansion — one alert to two contracts; mapper must fan out.
10. Date/number format normalization (alertPrice numeric vs strikePrice string; expiry format).

C. State / correlation gaps
11. Position tracking — exits need the open position and remaining quantity.
12. Parent/child correlation via parent_id (straddle legs, dip-to-primary).
13. Idempotency — map alert_id to a client order id (cOID) to avoid duplicates on retry.

D. Auto-trading policy gaps (business rules)
14. Sizing rules, max exposure, per-symbol limits.
15. Entry filters — trade every alert, or only certain riskLevels?
16. Straddle leg-failure handling (partial fill).
17. Exit reconciliation — tracked position vs IBKR position.


9. Implications for the Build

- The DataMapper is non-trivial — it parses two schemas, resolves option contracts via IBKR lookups, expands straddles, and applies policy fields the alert lacks. This is more than field renaming.
- State is required — a position/correlation store for exits and staged exits; the pipeline is not stateless in an auto-trading scenario.
- The four Response Scenarios now have concrete drivers: straddle leg partial fill (Scenario 3), staged/partial exits (Scenario 4).
- Reinforces the earlier finding that order submission is multi-step (resolve -> submit -> reply/confirm), now compounded by option-contract resolution and multi-leg/staged expansion.


10. Open Questions for the SME Deep-Dive

1. Confirm side semantics: entry = BUY-to-open, exit = SELL-to-close? Any short/write cases?
2. Where does position size come from (fixed lots, % capital, per-alert)?
3. Order type policy: market vs limit; is alertPrice/exit.price an execution limit or reference?
4. Resolve the optionType vs strikeDesc right discrepancy — which field is authoritative?
5. How is strikeDesc guaranteed parseable (formal grammar / fixed format)?
6. Straddle: two independent orders or a combo? Behaviour if one leg fails?
7. Staged exits: what proportion does each stage close? How is remaining quantity known?
8. Does every alert auto-trade, or are there filters (riskLevel, symbol allow-list, market hours)?
9. Is the parent of a dip/straddle always previously received (for correlation)?
10. Required idempotency / dedupe behaviour on repeated alert_id.
11. Can the client provide a defined, versioned ingest schema at the semantic level (types/enums + authoritative field meanings — option right, side, price semantics, strike/expiry formats, straddle-leg and staged-exit representation)? This is the single biggest lever on mapping accuracy.


11. Bottom Line

A single upstream alert does not map one-to-one to a single IBKR request. Each alert requires (a) an option contract-resolution sequence, (b) enrichment with order parameters the alert does not carry (quantity, side, order type, tif, account), and (c) potentially multiple order submissions (straddle legs; staged exits) — with stateful position/parent correlation for exits.

The Data Sync Layer / DataMapper is therefore non-trivial and stateful — more than field renaming. Feasibility is not in question; the outcome depends on two client/SME inputs: a defined semantic ingest schema and confirmed auto-trading policies (sizing, order type, straddle and staged-exit behaviour). With those, mapping confidence rises to ~90%+; without them, entry-alert mapping stays around ~55%.
