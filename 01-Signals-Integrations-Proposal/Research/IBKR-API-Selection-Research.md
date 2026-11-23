# IBKR API Selection — Research

**Project:** Signals Integration (`#SignalsIntegration`)
**Scope item:** In-Scope #4 (IBKR API Client) + response/position handling
**Date:** 4 September 2026
**Status:** Research / to be confirmed with IBKR and against live documentation

> **Note on sources:** External links and email addresses in this document are marked **[verify]** where they could not be confirmed against live IBKR documentation in this session. Confirm all URLs, endpoints, and contact addresses against the current IBKR site before relying on them. Endpoint behaviour was validated earlier in this project via a live probe (see `IBKR-Trigger-Research`), and that evidence is cited where relevant.

---

## 1. Clarified Requirement

New clarification received:

> Trigger a request to IBKR using the alert structure to **execute trades (auto)** and get details on **Open and Close data** pertaining to the symbol(s) in the alerts.

This means the IBKR API Client must do three things:

1. **Place orders** (auto-execute) from the alert — options orders (calls/puts/straddles), entries and exits.
2. **Retrieve open positions** for the alert symbols (what is currently held).
3. **Retrieve closed/execution data** (fills, close details) and P&L for those symbols.

> **Scope note (flag):** The earlier Requirement Context (v2) stated "auto-trade execution on the IBKR side is not in our scope — Dias.Works triggers the data feed and stores the response." This clarification **expands** that: the integration is now expected to **place executable orders** and **read back open/close positions**. This is a scope change to confirm with the client and reflect in the SoW / effort (raise via CR if it materially increases effort).

---

## 2. Question 1 — What is a suitable IBKR API for this purpose?

IBKR offers several programmatic surfaces. For **order execution + position/PnL retrieval** driven by a server-side pipeline (Azure, .NET), the realistic candidates are:

| API | Fit for this use case | Notes |
|-----|----------------------|-------|
| **Client Portal Web API (REST/WebSocket)** | **Primary candidate** | REST over HTTPS; supports order placement, positions, orders/trades, and P&L. Auth via Client Portal Gateway (session) **or** OAuth. Matches a server-to-server .NET integration. This is the surface probed earlier in the project (order submit + reply/confirm worked live). |
| **TWS API (socket-based)** | Alternative | Requires a running TWS or IB Gateway desktop app + persistent socket. The client SME (Shimming He) flagged connection-drop and batch/async concerns. Heavier to operate for an unattended server pipeline. |
| **FIX / CTCI** | Not suitable | For high-volume institutional order flow; overkill for 10–50 signals/day. |
| **Excel / RTD, DDE** | Not suitable | Desktop/spreadsheet integration. |

**Recommendation (provisional):** **Client Portal Web API** is the most suitable for this integration — it covers order execution and position/close/PnL retrieval over REST, aligns with the Azure/.NET server model, and was already exercised live in the earlier probe. The final choice (Web API vs TWS API) and the **exact endpoints** should be **confirmed with IBKR by email** per the SME recommendation (MoM 04 Sep 2026), because:

- IBKR is consolidating its web products under a single **OAuth 2.0 Web API** (noted earlier as beta / subject to change).
- The SME reported Web API session-id churn and TWS API connection instability — real operational factors to validate.

### Capability mapping (Client Portal Web API)
| Requirement | Capability area | Endpoint (indicative — **[verify]**) |
|-------------|-----------------|--------------------------------------|
| Auto-execute order | Orders | `POST /iserver/account/{accountId}/orders` (+ `POST /iserver/reply/{id}` for confirmations) — *validated live in earlier probe* |
| Resolve option contract | Contracts | `secdef/search` → `secdef/strikes` → `secdef/info` — *used live in earlier probe* |
| Open positions | Portfolio | `GET /portfolio/{accountId}/positions/{page}` — *called in earlier probe* |
| Live/closed orders + status | Orders | `GET /iserver/account/orders` ; order status endpoint — *called in earlier probe* |
| P&L | PnL | `GET /iserver/account/pnl/partitioned` (or portfolio ledger) — **[verify]** |
| Trades / executions (fills) | Trades | `GET /iserver/account/trades` — **[verify]** |

> "Open and Close data": **Open** maps to current **positions**; **Close** maps to **executions/fills + realized P&L** (and order status showing filled/closed). The exact endpoints for trades and partitioned P&L must be confirmed against live docs.

---

## 3. Question 2 — Is this in IBKR's documentation? Links

IBKR publishes API documentation on their Campus / API pages. **Links below are indicative and must be verified** (web lookup was unavailable when this note was written; confirm against the current IBKR site):

| Resource | Indicative location | Status |
|----------|--------------------|--------|
| Web API v1.0 documentation (Client Portal) | interactivebrokers.com — "Web API v1.0 Documentation" / IBKR Campus API page | **[verify link]** |
| Place order endpoint | Web API docs → Orders → Place Order | **[verify link]** |
| Positions / portfolio | Web API docs → Portfolio → Positions | **[verify link]** |
| Orders / trades / status | Web API docs → Orders / Trades | **[verify link]** |
| P&L | Web API docs → PnL | **[verify link]** |
| TWS API reference | interactivebrokers.com/campus/ibkr-api-page (TWS API) | **[verify link]** |
| Unified IBKR Web API (OAuth 2.0) | IBKR Campus — "Trading Web API" (consolidation, beta) | **[verify link]** |

> Prior verified references captured in `IBKR-Trigger-Research.(md/html)` include the placing-orders, place-order endpoint, session authentication, paper-trading, and Web API v1.0 pages. Reuse those confirmed links; the ones above are placeholders pending re-verification.

**Answer:** Yes — order placement, positions, orders/trades, and P&L are documented in the IBKR Web API. The precise endpoints and the current auth model (Gateway session vs OAuth 2.0) should be re-confirmed against the live docs at build time.

---

## 4. Question 3 — Is there an email to request API info from IBKR?

Per the SME recommendation (Shimming He, MoM 04 Sep 2026), the team should **email IBKR to confirm the suitable API and the relevant endpoint(s)** rather than assume.

- IBKR's API/technical support is typically reachable via **API Support** through the Client Portal message center, and historically via an **API support email** (commonly cited as `api@interactivebrokers.com`) — **[verify the correct current address with IBKR]**.
- The most reliable route is to raise a query from within the **IBKR Client Portal → Help / Message Center → API/Technical**, which routes to the API support desk and ties the request to the account.

**Recommended action:** send a written query to IBKR (via Client Portal message center and/or the API support email once confirmed) asking:
1. Which API is recommended for automated options order execution + position/PnL retrieval for our use case (server-side, low volume)?
2. The specific endpoints for: place order, positions, order status/trades (fills), and P&L.
3. Whether a **sandbox/test environment** is available, and if not, the recommended test approach.
4. Account type required and any trading-permission prerequisites.

A draft of this email should be prepared under `Communications/`.

---

## 5. Question 4 — Can we request a trial account as a Software Provider (not advisor)?

- IBKR offers **paper-trading accounts** to account holders (and demo accounts even before a live account) — confirmed in the earlier research; a paper account was set up and probed.
- **As a software provider (not an advisor):** Sleek Options is the account holder / client; Dias.Works is the software integrator. The trial/paper account is requested and held **by the client (Sleek Options)**, and Dias.Works integrates against it. This aligns with Bhargav's statement (MoM 04 Sep) that Sleek Options is a software provider, not an advisory organization, and the scope is limited to Signal Alerts → IBKR integration.
- **Constraints observed in earlier research:**
  - A **USD-to-USD paper account with virtual cash** could not be set up without State/Residence details; a Forex-conversion account was used for the probe. The proper dev/test account setup needs the client's account/residency details.
  - **Only a paper-trading account** is expected to be available (per SME); a dedicated IBKR "sandbox" may not exist — to confirm with IBKR (Question 3).
- **Action (open, per MoM):** Shekar (Chandrasekhar Vinnakota / Sleek Options) to explore the account setup; confirm whether the available account is dev/test or production; Prasanna to coordinate.

**Answer:** Yes — a **paper-trading account** can be requested, but it is held by the **client (Sleek Options)** as the account holder; Dias.Works integrates against it. Being a software provider (not an advisor) does not block this — it simply means the client owns the brokerage relationship and account. Confirm sandbox availability and the exact account type with IBKR.

---

## 6. Summary of Answers

| # | Question | Answer (provisional — confirm with IBKR) |
|---|----------|------------------------------------------|
| 1 | Suitable IBKR API? | **Client Portal Web API** (REST) — covers order execution + positions + trades/PnL; aligns with Azure/.NET server model; validated live in earlier probe. TWS API is the fallback. Confirm with IBKR. |
| 2 | In documentation? Links | Yes — orders, positions, trades, P&L are documented in the Web API. Reuse confirmed links from `IBKR-Trigger-Research`; re-verify current URLs. |
| 3 | Email to request API info? | Yes — via IBKR Client Portal message center (API/Technical) and/or the API support email (`api@interactivebrokers.com` **[verify]**). Draft query prepared under `Communications/`. |
| 4 | Trial account as software provider? | Yes — a **paper-trading account** held by the client (Sleek Options); Dias.Works integrates. Software-provider status is not a blocker. Confirm account type + sandbox availability. |

## 7. Open Items / Next Actions

1. **Confirm scope change:** auto order execution + open/close retrieval expands beyond the v2 "not our scope" note — confirm with client; assess effort / raise CR if material.
2. **Email IBKR** (Question 3) to confirm API choice, endpoints, sandbox availability, and account prerequisites — owner: Dias.Works.
3. **Re-verify** the documentation links and the API support email against the live IBKR site.
4. **Client to progress account setup** (Sleek Options / Shekar); confirm dev/test vs production and USD-to-USD vs Forex — Prasanna to coordinate.
5. **Confirm auth model** (Client Portal Gateway session vs OAuth 2.0) at build start, per the earlier portability caution.
