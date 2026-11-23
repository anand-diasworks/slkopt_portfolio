# IBKR Trigger — Research Charter

**Project:** Signals Integration (`#SignalsIntegration`)
**Scope item:** In-Scope #4 — IBKR API Client (authentication, request trigger, error handling, rate-limit handling)
**Type:** Research spike / feasibility validation (pre-project)
**Date:** 27 August 2026

---

## 1. Goal

Validate that, using the existing IBKR test account, we can:

1. Authenticate to IBKR programmatically.
2. Trigger a **mock** order request for **1–2 tickers**, built in IBKR's required format from **mock data** (no Signals Ingest upstream).
3. Capture and validate the IBKR **response**.

This de-risks the IBKR API Client work item before the paid engagement begins and produces evidence to close several open design items.

## 2. Feasibility Summary

**Verdict: Feasible.** A paper/test IBKR account supports authenticating, placing a small mock order, and reading the response — with no dependency on the Signals Ingest pipeline. The request is assembled from mock data in IBKR's required order format.

| Question | Answer |
|----------|--------|
| Trigger a mock request with 1–2 tickers using the test account? | Yes — resolve contract IDs (e.g. AAPL, MSFT), build the order payload, POST it in the paper account. |
| Validate the IBKR response? | Yes — order status, confirmation/reply prompts, and error JSON are returned. Enough to model Response Processing (Scenarios 1–4). |
| Possible without Signals Ingest? | Yes — the request is built from mock data; the upstream pipeline is irrelevant to this spike. |
| Automatable end-to-end? | Yes, except the one-time manual browser login the IBKR gateway requires (mandated by IBKR; cannot be automated away). |

## 3. Approach — Which IBKR API

**Chosen path: IBKR Client Portal Web API via the Client Portal Gateway (REST).**

- Individual accounts authenticate by running the **Client Portal Gateway** — a small local Java program. You log in once in the browser; it then routes authenticated REST calls.
- Orders are placed via `POST /iserver/account/{accountId}/orders` once a brokerage session is active.
- Paper/demo accounts are available to all account holders and support the full trading facilities in simulation — ideal for placing a mock order and validating the response.

**Alternative (not used for the spike):** TWS API (socket-based via TWS or IB Gateway). Heavier to stand up (needs a running desktop app + socket client). May be revisited for production. Note IBKR is consolidating its web products under a single OAuth 2.0 Web API; the Gateway path remains simplest for an individual trial account today.

*Content was rephrased from IBKR documentation for compliance with licensing restrictions.*

**References (IBKR official docs):**
- [Web API v1.0 Documentation](https://www.interactivebrokers.com/campus/ibkr-api-page/cpapi-v1/)
- [Placing Orders](https://www.interactivebrokers.com/docs/web-api/api/web-api/placing-orders)
- [Place Order endpoint](https://www.interactivebrokers.com/docs/web-api/v1/endpoints/orders/place-order)
- [Session Authentication](https://www.interactivebrokers.com/docs/web-api/authentication/sessions)
- [Paper Trading Account](https://www.interactivebrokers.com/campus/glossary-terms/paper-trading-account/)
- [Trading Web API (OAuth 2.0 consolidation)](https://www.interactivebrokers.com/campus/ibkr-api-page/web-api-trading/)

## 4. Scope

### In Scope
- Authenticate a brokerage session via the Client Portal Gateway.
- Resolve `conid` (contract ID) for 1–2 tickers (e.g. AAPL, MSFT).
- Build a mock order payload in IBKR's required format from mock data.
- Trigger the order (`POST /orders`) and handle the reply/confirmation flow.
- Capture the response; observe HTTP status codes, error JSON, and rate-limit/pacing behavior.
- Map observed responses to the four Response Scenarios.

### Out of Scope
- Signals Ingest / upstream pipeline (unavailable — mock data used instead).
- DataMapper (Sleek Options → IBKR field mapping) — separate work item.
- Production-grade retry, circuit-breaker, and monitoring.
- UI, persistence to the Sleek Options database, and P&L storage.
- Live trading (paper/simulated only).

## 5. Prerequisites

| # | Prerequisite | Owner | Status |
|---|--------------|-------|--------|
| 1 | IBKR test account credentials | Available (on file: `WorkingFiles/IBKR Test Account.txt`) | Ready |
| 2 | Confirm the account is a **paper trading** account (not live) | Dias.Works | To verify |
| 3 | Java runtime installed locally (Gateway requirement) | Dias.Works | To verify |
| 4 | Client Portal Gateway downloaded (requires accepting IBKR terms) | Dias.Works | To do |
| 5 | One-time manual browser login to activate the session | Dias.Works | Per run |

## 6. Validation Flow

1. **Preflight** — verify the Gateway is running and the brokerage session is authenticated (`GET /iserver/auth/status`). Prompt for the one-time login if needed.
2. **Resolve contracts** — look up `conid` for 1–2 tickers via `/iserver/secdef/search`.
3. **Build mock order** — construct the order JSON from mock data (no Signals Ingest).
4. **Trigger** — `POST /iserver/account/{accountId}/orders`; handle the reply/confirmation flow.
5. **Capture & validate** — save the response, classify it against Scenarios 1–4, and log HTTP/error/rate-limit behavior.

## 7. Response Scenarios to Exercise

| Scenario | Description | What to capture |
|----------|-------------|-----------------|
| 1 | All trades success | Order status + fill/confirmation payload |
| 2 | Request success, all trades failed | Failure detail / rejection reason |
| 3 | Request success, partial trade success | Mixed result handling |
| 4 | Partial failed processing | Behavior to define the Scenario 4 logic |

## 8. Success Criteria

- [ ] Authenticated brokerage session established via the Gateway.
- [ ] `conid` resolved for at least 1 ticker.
- [ ] Mock order successfully triggered (`POST /orders` accepted).
- [ ] IBKR response captured and saved as evidence.
- [ ] At least one non-happy-path response observed (rejection or error) and documented.
- [ ] HTTP status codes and any rate-limit/pacing behavior noted.
- [ ] Findings recorded and mapped to the open design items below.

## 9. Open Design Items This Spike Informs

| # | Open item (from Scope doc) | How this spike helps |
|---|----------------------------|----------------------|
| 1 | DataMapper validation rules (T2) | Reveals required vs. optional order fields IBKR enforces |
| 2 | Full list of IBKR API response codes | Captures real response/error codes observed |
| 3 | Retry strategy for failed trades (IBKR vs. us) | Shows what IBKR retries vs. what we must handle |
| 4 | Scenario 4 — partial failed processing logic | Observes partial-failure behavior directly |
| 5 | Specific IBKR API endpoints (may be multiple) | Confirms the endpoints actually needed |

## 10. Deliverables

- This charter (`IBKR-Trigger-Research.md`).
- A runnable spike (client + mock-data + run flow) — language TBD (recommended: C# to match production; Python/PowerShell for a faster spike).
- Captured request/response samples (evidence).
- A findings log answering the open design items.

## 11. Risks & Caveats

- **Manual login required:** IBKR mandates a human login per Gateway session; it cannot be fully automated.
- **Account type:** must confirm the credentials point to the paper environment before triggering any order.
- **Market data limits:** API market data may be limited/off-platform, but order placement and response validation (the actual goal) do not depend on live market data.
- **API consolidation:** IBKR is moving toward a unified OAuth 2.0 Web API; the Gateway approach is current and simplest for a trial account, but the production choice should re-confirm the recommended surface at build time.

> ⚠️ **CAUTION — Endpoint portability & authentication (carry into build).**
> The endpoints exercised in the probe (`/iserver/auth/status`, `/iserver/account/{accountId}/orders`, `/iserver/reply/{id}`, `/portfolio/{accountId}/ledger`, `/iserver/secdef/search`, etc.) are **real, official IBKR Client Portal Web API paths** and returned live responses. The **paths are the same across dev / test / prod** — what changes per environment is (a) the **account you authenticate as** (paper `DU`-prefix vs. live), and (b) the **data/permissions/funding** on that account, not the routes.
> **However:** IBKR is consolidating its web APIs under a single **OAuth 2.0 Web API**. The **endpoint paths largely carry over, but the AUTHENTICATION METHOD may change** — from the current browser-login-to-Gateway session model to OAuth 2.0 token-based auth. **Re-confirm the authentication approach (and the recommended API surface) at the start of the build** before committing the production IBKR client design.

## 12. Open Questions (for kickoff)

1. Language for the spike — C# (production-aligned) or Python/PowerShell (faster)?
2. Is Java installed, and are we cleared to download the Client Portal Gateway?
3. Confirm the test account is a paper trading account.
4. Which 1–2 tickers to use for the mock (default: AAPL, MSFT from the project ticker list)?
