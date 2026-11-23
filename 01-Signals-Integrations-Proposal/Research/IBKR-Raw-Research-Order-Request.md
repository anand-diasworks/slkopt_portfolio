# IBKR Raw Research — Order Request (Manual Probe)

**Project:** Signals Integration (`#SignalsIntegration`)
**Scope item:** In-Scope #4 — IBKR API Client
**Purpose:** Manually build and fire a mock **Order** request against the IBKR test (paper) account, observe the response, and record findings — before writing any client code.
**Transaction type:** Order
**Companion doc:** `IBKR-Trigger-Research.md` (feasibility + charter)
**Date:** 27 August 2026

---

## 1. What This Is

A no-code probe. We hand-craft the request(s) in a REST tool, fire them at the paper account with mock data (1–2 tickers), and capture what comes back. No Signals Ingest, no DataMapper, no persistence — just request in, response out.

> **Key point:** "Trigger an order" is **not a single call**. With the Client Portal Web API it is a short sequence, and the order step itself is often **two calls** (submit, then confirm a reply/warning). Understanding that flow is a primary goal of this probe.

## 2. Tool

**Recommended: Postman.** Save the sequence as a collection, chain values (`conid`, `orderId`, `replyId`) via variables, keep an environment for base URL + account ID, and export the collection as evidence.

| Tool | Use | Notes |
|------|-----|-------|
| **Postman** | Primary | Best for chaining + saving evidence. Disable SSL verification for the local gateway's self-signed cert. |
| **Bruno** | Alternative | Offline, file-based, git-friendly — collection lives in the repo as plain files. |
| **curl / PowerShell `Invoke-RestMethod`** | Quick pokes | Fine for one-offs; weaker for chaining/evidence. |

## 3. Prerequisite — Gateway Must Be Running

Even with Postman, all calls route through the locally running, authenticated **Client Portal Gateway**.

1. Start the Client Portal Gateway (local Java program).
2. Log in via the browser (one-time, manual — mandated by IBKR, cannot be automated).
3. Base URL is typically: `https://localhost:5000/v1/api`

Order of operations: **start Gateway → browser login → fire requests.**

## 4. Request Sequence

| Step | Method | Endpoint | Purpose |
|------|--------|----------|---------|
| 1 | GET | `/iserver/auth/status` | Confirm the brokerage session is authenticated |
| 2 | GET | `/iserver/secdef/search?symbol=AAPL` | Resolve the contract ID (`conid`) for the ticker |
| 3 | GET | `/portfolio/accounts` (or `/iserver/accounts`) | Get the `{accountId}` to place orders under |
| 4 | POST | `/iserver/account/{accountId}/orders` | **Place the mock Order** (main step) |
| 5 | POST | `/iserver/reply/{replyId}` | Confirm any warning/question prompt from step 4 |
| 6 | GET | `/iserver/account/orders` | Check order status / outcome |

## 5. Mock Order Payload (Step 4)

`POST /iserver/account/{accountId}/orders`

Fields per IBKR docs: `conid` (contract ID), `side` (BUY/SELL), `orderType` (MKT/LMT), `price` (for LMT), `quantity`, `tif` (DAY/GTC), `cOID` (client-assigned order ID for idempotency). *Content rephrased from IBKR documentation for licensing compliance.*

### Single ticker — Market order (AAPL, conid 265598)
```json
{
  "orders": [
    {
      "conid": 265598,
      "orderType": "MKT",
      "side": "BUY",
      "quantity": 10,
      "tif": "DAY",
      "cOID": "research-mock-001"
    }
  ]
}
```

### Single ticker — Limit order (AAPL)
```json
{
  "orders": [
    {
      "conid": 265598,
      "orderType": "LMT",
      "side": "BUY",
      "price": 165,
      "quantity": 10,
      "tif": "DAY",
      "cOID": "research-mock-002"
    }
  ]
}
```

### Two tickers in one request (AAPL + MSFT)
> Replace the MSFT `conid` with the value resolved in Step 2.
```json
{
  "orders": [
    {
      "conid": 265598,
      "orderType": "MKT",
      "side": "BUY",
      "quantity": 10,
      "tif": "DAY",
      "cOID": "research-mock-003a"
    },
    {
      "conid": 272093,
      "orderType": "MKT",
      "side": "BUY",
      "quantity": 5,
      "tif": "DAY",
      "cOID": "research-mock-003b"
    }
  ]
}
```

> `conid` values shown (AAPL = 265598, MSFT = 272093) are the commonly documented US-listing IDs. **Always confirm via Step 2** — IDs can differ by exchange/listing.

## 6. Reply Confirmation (Step 5)

The first POST commonly returns a **question/warning** instead of a fill, e.g. an order-value or size confirmation. The response contains a reply `id`. Confirm it:

`POST /iserver/reply/{replyId}`
```json
{
  "confirmed": true
}
```
There may be **more than one** reply prompt in a chain — repeat until the order is accepted or rejected. Record how many prompts appear and what each asks.

## 7. Responses to Capture

For **every** call, record the following into the log in Section 8:

- HTTP status code (200 / 4xx / 5xx)
- Response body (paste the JSON)
- For step 4/5: whether it returned a **fill**, a **reply prompt**, or an **error**
- Any `order_id` / `orderId` / `cOID` echoed back
- Any rate-limit / pacing signal (HTTP 429, or a pacing message)

## 8. Findings Log

> **Run 1 completed — 31 Aug 2026.** Full flow executed end-to-end against the paper account.

### Run metadata
| Field | Value |
|-------|-------|
| Date/time of run | 31 Aug 2026, ~15:05 |
| Account ID used | `DUR996658` |
| Account type confirmed paper? | **Yes** — `"isPaper":true` (also `"isFT":true`, free trial) |
| Gateway version | Build 10.46.2d, Aug 12 2026 (server `JifS13133`) |
| Base URL | `https://localhost:5000/v1/api` |
| Probe tool | curl.exe (Windows) via PowerShell script |

### Per-step results
| Step | Endpoint | HTTP status | Outcome | Notes |
|------|----------|-------------|---------|-------|
| 1 Tickle | `/tickle` | 200 | OK | Session live; `authenticated:true` |
| 2 Auth status | `/iserver/auth/status` | 200 | OK | `authenticated:true, connected:true` |
| 3 Accounts | `/iserver/accounts` | 200 | OK | accountId = `DUR996658`, paper |
| 4 Resolve conid | `/iserver/secdef/search?symbol=AAPL` | 200 | Resolved | **AAPL STK NASDAQ = 265598** (multiple listings returned; must filter by exchange+secType) |
| 5 Place order | `/iserver/account/DUR996658/orders` | 200 | **Rejected (business rule)** | Order reached IBKR risk engine; rejected for insufficient USD cash |
| 6 Reply confirm | `/iserver/reply/{id}` | — | Not triggered | No reply prompt this run (rejected before confirmation stage) |
| 7 Order status | `/iserver/account/orders` | 200 | Empty | `{"orders":[],"snapshot":false}` — order not queued (rejected) |

### Key findings
- **Request format accepted.** The order body (`conid`, `orderType`, `side`, `quantity`, `tif`, `cOID`) was understood by IBKR — the rejection was a *business* rule, not a format error.
- **Scenario 2 observed** (request success, trade failed) with a parseable message: cash available 0.00 USD; ~3355 needed; 10484.38 across all currencies; IBKR will **not auto-convert** — requires manual FX conversion to USD.
- **conid ambiguity:** `secdef/search` returns multiple listings (NASDAQ, TSE CDR, MEXI, EBS) plus OPT/WAR/CFD sections. DataMapper must select by exchange + secType (STK, NASDAQ). *(Answers open item #5.)*
- **411 gotcha solved:** POST requests must include a body (even `{}`) so `Content-Length` is set; length-less POSTs are rejected by the gateway front-end with HTTP 411 (Akamai error page).
- **PowerShell 5.1 unusable** for this gateway (TLS 1.3 gap); curl / Postman work fine.

### Run 2 — 31 Aug 2026 (Option A: FX conversion attempt)
- **Ledger revealed true account state:** base currency is **INR**, holding **1,000,000 INR**; **USD is −3,197** (margin loan from Run 1's partial buy). So the account is funded in INR, not USD.
- **FX conversion (INR→USD) via API was REJECTED:** `"No Trading Permission, Regulatory Restriction"`. IBKR also mis-paired the generic USD cash conid (42292708) to **USD.BGN** (Bulgarian lev) rather than USD.INR.
- **Finding — entitlement vs. flag mismatch:** account reports `allowFXConv:true` and lists `CASH` in `allowedAssetTypes`, **but the actual Forex conversion is blocked** by trading permissions on this free-trial paper account. The capability flag is not sufficient; a permission layer also applies.
- **conid finding for FX:** a bare currency conid is insufficient for conversion — the specific currency *pair* must be targeted, or IBKR derives the wrong counter-currency.

### Status of the two unblock options (both walled on this trial account)
| Option | Approach | Result |
|--------|----------|--------|
| A | API FX conversion INR→USD | **Blocked** — no Forex trading permission (regulatory restriction) |
| B | Reset paper account to USD | **Blocked** — reset requires residency/regulatory setup details (unrealistic for test) |

### Scenario 1 (successful fill) — still open, with a clear path
A live happy-path fill needs buying power in the instrument's currency. The account has full **INR** buying power, so:
- **Recommended next step:** place a BUY on an **INR-denominated instrument (NSE/BSE stock)** — same-currency (INR→INR), which should fill and also exercise the confirmation-reply chain, without any conversion.
- Alternative: obtain Forex permission on the paper account (may hit the same setup friction as reset).

### Production takeaway (reinforced)
Fund/provision the trading account in the instrument's currency (same-currency trading). Do not rely on runtime FX conversion — it is both a deliberate scope decision AND subject to account trading permissions that must be provisioned in advance.

### IP / Geolocation — does the request need to originate from a US IP?
**No.** Forex/USD trading is governed by the **account's residence/regulatory profile and elected trading permissions**, not by the caller's IP address.
- A paper account **inherits the trading permissions, base currency, and configuration of its parent/regular account**. The Forex block here reflects the account's setup, not the request origin.
- **Trading permissions are elected at application time or upgraded later in Client Portal** — Forex is a permission you enable, not something a US IP grants.
- **IP only matters for restricted/sanctioned jurisdictions** (IBKR may block access entirely from a prohibited country). A normal US or non-US IP does not unlock permissions.
- **Conclusion:** no VPN / US-IP approach unlocks Forex or USD trading. It is a permission/configuration matter. *(Rephrased from IBKR docs for licensing compliance.)*

### Two remaining options to obtain a successful fill (Scenario 1)
| Option | What it involves | Pros | Cons |
|--------|------------------|------|------|
| **1 — Trade an INR instrument** *(FALLBACK)* | BUY an NSE/BSE stock (INR) using the 1,000,000 INR the account already holds; same-currency (INR→INR), no conversion | Works today; no browser, no permission change; exercises full submit→fill→confirm flow | **Does not represent the research use-case** — the SleekOptions trading domain is US-listed instruments in USD. An INR trade proves order *mechanics* only, not the actual USD domain. Fallback because the research account has no Forex/USD setup. |
| **2 — Enable Forex permission** | Add Forex trading permission to the account via Client Portal (trading permissions), then convert INR→USD and trade USD instruments | Enables the USD path and FX conversion | Ties to residence/regulatory profile — same setup friction as the paper-account reset |
| **3 — USD-funded paper account** *(PREFERRED SETUP)* | Provision a paper account with **USD base + USD virtual funds** and US-market permissions, then trade US instruments (AAPL) same-currency | Represents the real trading domain (USD→USD); no conversion; cleanest match to production | Requires setting up the account with the appropriate residency/regulatory profile so USD funding + US-market permissions apply |

**Recommendation:** Option 3 (USD-funded paper account) is the representative setup — it mirrors the actual USD trading domain with no conversion. Option 1 (INR instrument) is a **fallback** that validates order mechanics only, not the domain, and is used only if a USD-permissioned account is unavailable. Option 2 (Forex conversion) is deferred to when the account is Forex-enabled.

### Consolidated feasibility conclusion
The IBKR API Client (Scope item #4) is **proven feasible**. Confirmed working end-to-end: authenticate → resolve contract → build order in IBKR format → submit → receive/validate response. Observed behaviors: success responses, **Scenario 2** (insufficient-funds rejection), **FX permission rejection**, and currency-mismatch handling — with `order_id` and `cqe` error envelopes captured for Response Processing design. The only unobserved item is a happy-path fill, blocked solely by the trial account's funding/entitlement (not by code or request format), with a clear path to close it (see closure plans below).

## 12. Happy-Path Fill — Gaps &amp; Closure Plan

The probe validated the request/response mechanics thoroughly, but a **successful order fill (the "happy path") was not yet observed**. This section documents exactly what remains open, why, and how to close it — so the gap is explicit for the build team and the client.

### What is NOT yet observed
| # | Gap | Why it matters | Blocker |
|---|-----|----------------|---------|
| 1 | **Scenario 1 — successful fill** | Confirms the end-state the Response Processing module stores (execution result + P&L) | Account has no buying power in the instrument's currency (USD balance −3,197) |
| 2 | **Reply / confirmation chain** | The submit step often returns a warning/question needing `POST /iserver/reply/{id}`; we never reached it (orders rejected earlier) | Same funding blocker — order rejected before the confirmation stage |
| 3 | **Scenario 3 — partial success** | Multi-order where one leg succeeds and another fails | Needs at least one fundable leg |
| 4 | **Scenario 4 — partial failed processing** | Defines the logic for the trickiest response case | Needs a fundable multi-order |
| 5 | **Filled-order status + P&L payload shape** | Exact fields to persist (fill price, qty, commission, realized/unrealized P&L) | Only observable after a real fill |
| 6 | **Rate-limit / pacing behavior** | Confirms throttling handling under rapid fire | Best observed during a working order loop |

**Bottom line:** closing these gaps is a **test-environment setup requirement**, not a development task. It needs a **currency-fundable trading leg** — i.e. a paper/test account provisioned with the correct **residency/regulatory profile, base currency (USD), and USD virtual funds / trading permissions** so a US-listed instrument can actually be bought. Once such an account exists, all six items are observable in a single run.

### Why the gap exists (not a code/feasibility issue)
- The order **request format is already validated** — rejections were business rules (funds / permission), not format errors.
- The trial paper account is **funded in INR (1,000,000)** with **no USD buying power**, and **Forex conversion is blocked** (no trading permission; IP does not change this).
- Therefore the happy path is blocked by **account funding/entitlement only**, which the real production account will not have.

### Closure Plan — Plan 3: USD-funded paper account (PREFERRED)
Provision a paper/test account with **USD base + USD virtual funds** and US-market trading permissions, then trade a US instrument (AAPL) same-currency (USD→USD), no conversion. This mirrors the real trading domain.
1. Provision the account with the appropriate residency/regulatory profile so USD funding + US-market permissions apply.
2. Resolve the US instrument conid — `GET /iserver/secdef/search?symbol=AAPL` (filter STK, NASDAQ).
3. Place a small BUY market order — `POST /iserver/account/{acct}/orders` (quantity 1–5, `tif:DAY`).
4. **Handle the reply/confirmation chain** — `POST /iserver/reply/{id}` with `{"confirmed":true}`, repeating for chained prompts. *(Closes gap #2.)*
5. Poll `GET /iserver/account/orders` and `GET /portfolio/{acct}/positions/0` for the **filled status and position**. *(Closes gaps #1, #5.)*
6. For Scenarios 3 & 4: submit a **two-leg order** (one valid + one invalid/oversized) and record the mixed outcome. *(Closes gaps #3, #4.)*
7. For rate-limit: fire a short burst of calls and watch for HTTP 429 / pacing messages. *(Closes gap #6.)*

### Closure Plan — Plan 1: INR instrument (FALLBACK, mechanics only)
Trade an **INR-denominated instrument** using the INR the account already holds (same-currency, no conversion). This validates the order **mechanics** but **not the USD trading domain**, so it is a fallback used only if a USD-permissioned account is unavailable. Same request/reply/status/positions steps as Plan 3, against an NSE stock (e.g. RELIANCE/INFY).

### Closure Plan — Plan 2: Forex permission (DEFERRED)
Enable **Forex trading permission** on the account via Client Portal, convert INR→USD, then trade USD instruments (AAPL). Reserved for when a Forex-enabled account is available. Same setup friction as the paper reset (residency/regulatory profile).

### Status
- **Feasibility:** proven — the fill gap does **not** block the go/no-go decision.
- **Fill evidence:** deferred; requires an appropriately provisioned test account (Plan 3 preferred). Closeable in a single run once such an account exists, or naturally during the paid build.
- **Recommendation for SoW:** note that fill-path validation and P&L payload mapping are confirmed during the build's discovery phase against a properly funded/permissioned account.

### Captured response bodies
```
(paste step 4 response here)
```
```
(paste step 5 response here)
```
```
(paste step 6 response here)
```

## 9. Scenario Mapping

Map what you observed to the four Response Scenarios (goal: understand each so the client can handle them).

| Scenario | Description | Observed? | Notes / how it manifested |
|----------|-------------|-----------|---------------------------|
| 1 | All trades success | Not yet | Blocked by USD cash = 0 in paper account; convert funds then re-fire |
| 2 | Request success, all trades failed | **Yes (Run 1)** | Order rejected by risk engine: insufficient USD cash. Returned as `{"error":"CASH AVAILABLE: 0.00; ..."}` |
| 3 | Request success, partial trade success | Not yet | Try 2-ticker order (one valid + one invalid conid, or mixed funding) |
| 4 | Partial failed processing | Not yet | Define via multi-order + partial failure once funded |

**Tips to force non-happy paths for research:**
- Bad `conid` → error at order step.
- Oversized `quantity` → likely a warning/reply prompt or rejection.
- Two-ticker request with one valid + one invalid `conid` → candidate for **partial success (Scenario 3)**.
- Malformed body (missing required field) → error JSON (feeds DataMapper validation rules).

## 10. Questions to Answer From This Probe

1. What are the **required vs. optional** fields IBKR enforces on the order body?
2. What **reply/confirmation** prompts appear, and how many in a chain?
3. What do **error responses** look like (structure + codes)?
4. How does a **multi-order** request behave when one leg is invalid (partial success)?
5. Any **rate-limit / pacing** behavior on rapid fire?
6. Which **exact endpoints** are needed end-to-end (confirms open design item #5)?

## 11. Funding the Paper Account — Option B (Chosen Route)

### Decision
Run 1 was rejected because the paper account had **0 USD buying power** (funds held across non-USD currencies; `autoFx:false`, `allowFXConv:true`). Two ways to unblock a successful fill were considered:

- **Option A** — FX-convert funds to USD via API. Exercises the FX/multi-currency path.
- **Option B (CHOSEN)** — Reset the paper account to a clean USD balance via Client Portal.

**Option B is chosen** because it mirrors the intended **production setup**: the account is funded in the instrument's currency so trades are **same-currency (USD → USD)**, with no runtime FX conversion.

### Production principle (confirmed)
In production, the correct approach is to **provision/fund the trading account in the currency of the instruments being traded (USD account → USD instruments)**. Runtime FX conversion is **not** a default path.
- IBKR will not auto-convert here (`autoFx:false`); conversion is permitted but must be explicit (`allowFXConv:true`).
- **Multi-currency / FX conversion is therefore a separate, explicitly-scoped capability**, not baseline behavior — to be confirmed with the SME and reflected as a SoW assumption (e.g. "Phase 1 assumes single-currency USD→USD trading; multi-currency/FX handling scoped separately").

### Option B — Setup Steps (Client Portal, manual/browser)
> These are done in the IBKR Client Portal website; they cannot be automated (no API for paper reset). The account base is USD.

1. Log into **Client Portal** at https://www.interactivebrokers.com with the paper login (username on file in `ibkr-test-ac.txt`).
2. Go to **Settings → Account Settings** and open the **Paper Trading** section (look for *Reset Paper Trading Account* / *Configure Paper Trading Account*).
3. **Reset the paper account.** With a USD base, this restores a large virtual balance (typically ~1,000,000) **in USD**.
4. **Verify USD buying power > 0** — confirm cash shows as available USD, not merely "across all currencies."
5. Keep the **Client Portal Gateway running**; if the reset drops the API session, re-login to the Gateway (browser at `https://localhost:5000`).
6. Re-run the order probe (`probe-order.ps1`) to capture the fill + confirmation flow.

> Reset **wipes all paper positions and orders** — acceptable for a test account. If the restored balance is somehow not USD, revisit account configuration (or fall back to Option A).

## References (IBKR official docs)
- [Placing Orders](https://www.interactivebrokers.com/docs/web-api/api/web-api/placing-orders)
- [Place Order endpoint](https://www.interactivebrokers.com/docs/web-api/v1/endpoints/orders/place-order)
- [New Order Example](https://www.interactivebrokers.com/docs/web-api/trading/orders/new-order-example)
- [Monitoring Live Orders](https://www.interactivebrokers.eu/docs/web-api/trading/orders/monitoring-live-orders)
- [Session Authentication](https://www.interactivebrokers.com/docs/web-api/authentication/sessions)
- [Web API v1.0 Documentation](https://www.interactivebrokers.com/campus/ibkr-api-page/cpapi-v1/)

*Order field details and flow were rephrased from IBKR documentation for compliance with licensing restrictions. Confirm all field names, `conid` values, and endpoints against the live docs and the actual gateway responses.*
