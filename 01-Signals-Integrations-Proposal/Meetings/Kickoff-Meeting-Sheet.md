# Signals Integration — Kickoff Meeting

**Project:** Signals Integration (Phase 1) — Data Sync Layer + IBKR Integration
**Between:** Sleek Options &amp; Dias Works
**Date:** __________________   **Duration:** ~90 minutes

---

## Agenda

1. IBKR Research — updates
2. Proof-of-Concept — results
3. Schedule &amp; Dependencies
4. Next steps &amp; actions

---

## 1. IBKR Research — Updates

We evaluated how best to integrate with Interactive Brokers and validated the approach.

- **Chosen integration:** IBKR Client Portal Web API (REST) — the most direct path for the order and data calls this project needs.
- **How order placement works:** placing an order is a short sequence — authenticate → resolve the exact contract → submit the order → confirm any prompt → check status. Understanding this shaped the design.
- **Instrument resolution:** a single ticker can map to multiple listings (different exchanges/currencies); we select the correct one.
- **Currency approach:** trades are placed in the account's funded currency (USD account → US instruments). This keeps Phase 1 clean and avoids currency-conversion complexity.

**Notes:**
_______________________________________________________________
_______________________________________________________________

---

## 2. Proof-of-Concept — Results

We ran a live proof-of-concept against IBKR using the sample alert data and a test (paper) account.

### What we demonstrated
- Live, authenticated connection to IBKR.
- Resolved the correct contracts for your alert instruments (SYF, HOOD, CCJ, ENPH).
- Pulled live market data (last / bid / ask / volume) for those instruments.
- Submitted an order that IBKR accepted and assigned an order id — confirming the end-to-end submission path.

### What this means
- **The integration mechanics are proven** — connect, resolve, request data, submit orders.
- Remaining validation (a full trade fill in the live trading currency) depends on a properly provisioned trading account — see dependencies.

### One dependency this surfaced
- To validate real US-dollar trades and the full set of trade-response scenarios, a **USD-funded, US-market-permissioned test account** is needed. This is a setup/provisioning step, not a technical limitation.

**Notes:**
_______________________________________________________________
_______________________________________________________________

---

## 3. Schedule &amp; Dependencies

The plan is approximately **4 weeks of development + 1 week go-live**, measured from **T** (the kickoff / sign-off date).

### Timeline (relative to T)
| Week | Focus |
|------|-------|
| Week 1 | Discovery &amp; Design — codebase walkthrough, SME session(s), confirm the alert schema, IBKR elaboration |
| Weeks 2–3 | Build — Data Mapper, IBKR integration, response handling, logging |
| Week 4 | Testing — trade-response scenarios + end-to-end validation |
| Week 5 | Go-live — deployment + hypercare |

### What we need from Sleek Options
| # | Item | Needed by |
|---|------|-----------|
| 1 | Read-only code repository access + codebase walkthrough | T (Week 1 start) |
| 2 | SME deep-dive session(s) | Week 1 |
| 3 | Sample request/response data for the Sleek Options API | T (Week 1 start) |
| 4 | Defined alert schema (field meanings: option right, side, price, strike/expiry, straddle &amp; staged-exit) | Week 1 |
| 5 | IBKR API access (sandbox / paper) | Week 1 |
| 6 | USD-funded / permissioned IBKR account | Week 3 |
| 7 | Azure environment access (deployment + logging) | Week 4 |
| 8 | Timely feedback on design decisions | within 2 business days |

### Two items that most influence the timeline
- **The alert schema** — clear, agreed field meanings let us map alerts to orders accurately and quickly.
- **The USD-funded account** — required to validate live trades before go-live.

### Good to know
- A timeline variance of ~25–30% may apply based on discovery findings; we'll flag any change before build. **The fixed price is unaffected.**
- Any delay in the items above shifts the dependent milestones by a similar amount.

**Notes:**
_______________________________________________________________
_______________________________________________________________

---

## 4. Next Steps &amp; Actions

- Confirm **T** (kickoff / sign-off date), or the path to it.
- Assign owners &amp; target dates for each dependency above.
- Schedule the **SME deep-dive** and **codebase walkthrough** (Week 1).
- Confirm platform details (e.g. .NET version) and trading policy (position sizing, order type).

### Action items
| Action | Owner | Due |
|--------|-------|-----|
| | | |
| | | |
| | | |
| | | |

---

*Prepared by Dias Works for the Signals Integration kickoff. "Dias Works" and "DWI Agency" are trading names referring to the legal entity Dotweb Ideas LLP.*
