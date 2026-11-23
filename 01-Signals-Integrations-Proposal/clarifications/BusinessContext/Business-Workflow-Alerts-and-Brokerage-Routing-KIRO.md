# Signals Integration (Phase 1) — Business Workflow: Alerts & Brokerage Routing

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Prepared by:** Dias.Works
**Purpose:** Explain how Sleek Options (SO) serves its customers — (a) how alerts work for customers as a process flow, and (b) how SO routes alerts to brokerage sources. This is a shared-understanding document, built from the project's own files.
**As of:** 23 October 2026

> **Source note:** Everything below is drawn from existing project material — `RequirementContext.md`, `High-level-flow.md`, the 14-Oct IBKR Minutes, the `Alert-IBKR-Test-Report.html` mapping, the daily alert logs, and `Initial-Discussion.txt`. Where the files do **not** settle a point, it is flagged as **[Open / not documented]** rather than assumed.

---

## 1. Who SO serves (context)

- **Customer type:** Individuals interested in options trading, subscribing for daily signals. ~5 customers on annual subscriptions ($999); started B2C, moving toward B2B. Claimed signal success rate ~90%. *(`Initial-Discussion.txt`)*
- **Platform:** An in-production Stock Alerts platform — .NET / C# / ASP.NET, SQL Server, hosted on GoDaddy; front end in Dot Net. *(`RequirementContext.md` — Background; `Initial-Discussion.txt`)*
- **What the customer gets:** Actionable trading signals ("alerts") surfaced on the **SO website**, which can then be acted on — manually by the customer, or automatically by routing to a connected brokerage (the integration this project builds).

---

## 2. How alerts work for customers (process flow)

### 2.1 Two views of the flow

The project documents describe the alert journey at two levels. Both are true; they describe different stages of the same system.

**(a) Proposal-level / canonical architecture** — `High-level-flow.md` (Draft 1):

```
Signal Provider / Polygon (Webhook Feed)
  → Signal Receiver API (ASP.NET Core)
  → Payload Validation & Authentication
  → Store Raw Signal Data (SQL Server)
  → Signal Processing & Normalization
  → User Validation  → (User exists in platform?)
        → No  → Reject / Log Error
        → Yes → Generate Trading Option Suggestions
  → Canonical Data Model Mapping Layer
  → Prepare Sync Payload → { Raw Signal Data, Option Recommendation }
  → IBKR Integration API Layer → IBKR Public APIs
  → Sync Status Tracking → Audit Logs / Monitoring & Alerts → Operations Dashboard
```

This is the aspirational end-to-end: upstream signal feed → validate → normalize → confirm the user → generate an option recommendation → map to a canonical model → sync to the broker → track/audit.

**(b) As-built integration path** — what the implemented utility actually does (14-Oct Minutes; alert logs):
Alerts live in the **SO production database and website**. A webhook service reads each alert, applies filtering, builds a broker-specific order payload, and posts it to the broker. In the current build, the inbound source for the live integration is the **SO platform/DB**, not Polygon directly.

> **[Open / not documented]** The proposal diagram shows **Polygon** as the inbound signal source, while the as-built path reads alerts from the **SO DB/website**. The two are not fully reconciled in the files. Treat Polygon as the upstream origin feeding the SO platform, and the SO platform as the source the integration reads from.

### 2.2 Alert types

Alerts are classified on two axes, both of which drive downstream behaviour:

| Axis | Values | Meaning / effect |
|------|--------|------------------|
| **Entry vs Exit** | `entryAlert`, `exitAlert` | Drives order **side**: entry = **BUY**, exit = **SELL**. *(`Alert-IBKR-Test-Report.html` §4.1)* |
| **Option type** | Calls, Puts, **Straddles** | Drives **right** (C/P). A **Straddle = 2 legs** (Call + Put). At the DB level a straddle already arrives as **two separate alerts** (opposite positions); the task is to read the strike description and set call/put. *(14-Oct Minutes §16; `MoM-04Sep2026`)* |

**Staged exits:** Exit alerts are *staged* — they carry `exit1` / `exit2` / `exit3` stages (each with price/date/reason) plus `exit1Triggered` / `exit2Triggered` flags. Example reasons seen in logs: ">= 50% from alert price", "Emergency Exit (-60% from entry)". *(alert logs; `Alert-IBKR-Test-Report.html` §4.1)* See §2.3 for how the three stages map to quantity.

### 2.3 Staged exits & the "3/1/1/1" quantity rule

A position opened by an entry alert is closed in **up to three stages**, not all at once. This is the "3/1/1/1" pattern, and it is **answered** in the clarifications. *(`Consolidated-Responses.md` SLK-2; `Tracker-Cell-Ready-Responses.md` Row 2)*

- **Enter 3** contracts on the entry alert. Quantity is **3 per alert** — hardcoded for now, and **not** a multiple of any alert value.
- **Close 1 at each staged exit:** 1 at `exit1`, 1 at `exit2`, 1 at `exit3`.
- The three exits (1 + 1 + 1) sum back to the 3 opened, so the position is fully unwound by `exit3`. Hence **3 in, 1+1+1 out → "3/1/1/1"**.

How the stages fire (from the alert fields):

| Field | Carries | Typical trigger (from logs) |
|-------|---------|------------------------------|
| `exit1` | `price`, `date`, `reason` | Profit-taking, e.g. ">= 50% from alert price" |
| `exit2` | `price`, `date`, `reason` | Next staged take-profit |
| `exit3` | `price`, `date`, `reason` | Emergency / stop, e.g. "Emergency Exit (-60% from entry)" |
| `exit1Triggered` / `exit2Triggered` | `true`/`false` | Which earlier stages already fired (tells the system where in the sequence an incoming exit sits) |

Order-side behaviour: each exit maps to a **SELL**. For exits only, the handler first reads P&L (`GET account/pnl/partitioned`) before selling, because a SELL closes an existing position whereas a BUY entry has none yet. *(`Alert-IBKR-Test-Report.html` §3; ENPH "Exit-3 Emergency Put" trace where `exit1Triggered & exit2Triggered = true`)*

> **Notes & still-open:** Variations are possible (e.g. size 4 as 2/1/1), but the agreed first-cut is **3 in, 1+1+1 out**; quantity sent to IBKR is always **3**. Scaling to multiples (6, 12, …) is a future UI-driven feature. **Open:** the production Web API/alert is expected to carry quantity (not visible in current samples) — confirm against the Web API documentation. Per-stage **order type** (entry marketable-limit; exit-1/2 limit sell; exit-3 aggressive marketable-limit — vs Shimming's Relative/REL proposal) is tracked separately under SLK-3.

### 2.4 Custom alert filtering ("custom logic")

Before an **entry** alert is turned into a broker order, the integration applies filter gates. Only alerts that pass all gates proceed to payload build:

1. **Underlying price ≥ 5** — skip low-priced underlyings.
2. **Algo type** — filter by `algoType` (see §4).
3. **Symbol allow-list** — the symbol must be in the configured allowed list.

*(14-Oct Minutes §16)*

Straddle handling in build: detect whether the alert is a straddle, then read the strike description — if it indicates calls → call type, else put type — and set the option-type values. *(14-Oct Minutes §16)*

> **Known gap:** This filtering (price ≥ 5, algo type, symbols) and straddle option-type detection is **not yet in the IBKR handler** — it exists in the pre-existing **Tradier** implementation and is being brought to parity. Tracked as **A14 / A15** in `Follow-up-Items-Open-Actions-and-Questions.md`. Straddles are **filtered out in Phase 1** (deferred to a later phase).

> **Known issue:** Web-app alerts and API alerts do **not always match** (a filtering-logic discrepancy flagged by the client). Under investigation. The goal is that API alerts match the SO website.

---

## 3. How SO routes alerts to brokerage sources

### 3.1 Broker-agnostic routing design

The integration is a **webhook service** that is broker-agnostic by design. Per the walkthrough *(14-Oct Minutes §16)*:

```
Load all configs
  → loop over each webhook (each webhook = one API call / one broker target)
      → apply filters (entry alerts: price ≥ 5, algo type, symbol allow-list)
      → BuildPayload  (transform the alert into that broker's order shape)
      → POST to the configured broker URL   (Tradier / IBKR / ...)
```

Each configured webhook entry carries a **target URL**, an **API key / ID**, and **filters** (algorithm type, symbols, option type) — held in `appsettings.json` today, intended to move to DB/ENV later. A single gateway handles multiple configs; multi-gateway per account is future work. *(14-Oct Minutes §16, §17, §18)*

### 3.2 The brokerages

| Broker | Role in the project |
|--------|---------------------|
| **IBKR** (Interactive Brokers) | **Phase 1 integration target** — the broker being built in this project. |
| **Tradier** | Pre-existing reference implementation SO already runs. The IBKR handler is being brought to **"Tradier parity"** (filtering + entry/exit detection). *(A15)* |
| **C2** (Collective2) | Named as an existing integration. The 23-Oct test report notes straddle handling "matches how the existing **C2 / Tradier / TraderPost** integrations treat a straddle as a single inferred leg." |

> **Naming caution:** Elsewhere in the project, tokens like "IBKR-C2" / "Row C2" refer to an **IBKR multi-account licensing question / schedule row ID**, *not* the broker Collective2. Collective2-the-broker is referenced only in the 23-Oct test report.

### 3.3 IBKR routing specifics (the Phase 1 target)

- **Per-account routing:** `dbo.gateway_sessions` maps `accountId → gateway URL` (plus IBKR userId). The webhook **routes each alert by `accountId`** to the right gateway session. *(Implementation plan; 14-Oct Minutes §15)*
- **One common endpoint, credentials differ:** There is a single common gateway host/endpoint; what differs per user is **credentials / session**. The host URL and endpoints don't change — only user credentials change account to account. *(14-Oct Minutes §15)*
- **Session management:** Session validity is auto-checked (~every 30 min); invalid sessions trigger re-authentication. *(14-Oct Minutes §15)*
- **Connectivity:** IBKR Client Portal **Gateway (Docker)** exposes the Web API at `https://host:500X/v1/api`; auth via headless auto-login. Chosen API = **Web API + OAuth** (TWS ruled out); production needs IBKR third-party OAuth.
- **Account config not hard-coded:** The IBKR gateway/account ID is read from the table (account-to-config mapping lives in config/DB). *(14-Oct Minutes §18)*

### 3.4 IBKR API call sequence (per alert)

All calls go to the gateway base `/v1/api` *(`Alert-IBKR-Test-Report.html` §3)*:

1. `GET iserver/auth/status` — session logged in / connected?
2. `GET iserver/accounts` — which account + `isPaper` safety check.
3. `GET iserver/secdef/search?symbol=…` — resolve symbol → `conid`.
4. *(options mode)* `GET iserver/secdef/info?conid=…&secType=OPT&strike=…&right=…&month=…` — resolve exact option contract.
5. `GET iserver/account/pnl/partitioned` — **exits only** (a BUY entry has no position yet).
6. `POST iserver/account/{acct}/orders` — place the order (MKT, qty = base 3 × webhook).
7. `POST iserver/reply/{id}` — auto-confirm IBKR warning prompts (price band / "no market data").
8. `GET iserver/account/orders` — poll status (×2), stop early on Filled; if still open (market closed) → reconcile later.

### 3.5 Request / response payload shapes (from live logs)

**Request (alert → IBKR):**
```json
{"leg":"SINGLE","symbol":"DELL","right":"P","side":"BUY","strike":455,
 "expiry":"20261030","quantity":3,"alertId":"<guid>"}
```

**Response — SUCCESS:**
```json
{"status":"SUCCESS","accountId":"DUR292360","conid":923032702,"side":"BUY",
 "orderId":"1663758608","orderStatus":"PreSubmitted|Filled|Submitted",
 "fillPrice":0.33,"realizedPnl":null,"rejectReason":null}
```

**Response — FAILED** *(HTTP 422, mostly on SELL/exit attempts)*:
```json
{"status":"FAILED", ... ,"orderId":null,"rejectReason":"no order id returned"}
```

**Response — NOT_EXECUTED** *(contract unavailable)*:
```json
{"status":"NOT_EXECUTED",
 "reason":"exact option contract not available (...)",
 "attemptedContract":"STX 705 Call exp 20261106"}
```

---

## 4. Trading algorithms — Swing & Scalp

In the documented material, **Swing** and **Scalp** appear as **algorithm types carried on the alert** (`algoType`), not as separately defined strategies.

- The alert JSON carries `algoType` (e.g. `"algoType":"scalp"`).
- The alert's display category reflects it, e.g. "Straddles-Primary (Scalp Algo)", "Puts-Primary (Swing Algo)".
- `algoType` is one of the **entry-alert filter gates** — "filter by algo type" — used to decide whether to place an order (§2.3).

> **[Open / not documented]** The files do **not** define what Swing vs Scalp *mean* as trading strategies, nor the rules that distinguish them. They are documented only as an alert attribute used as a routing/filter gate.

---

## 5. Alert → IBKR order mapping (summary)

From `Alert-IBKR-Test-Report.html` §4 (the readable counterpart of `Alert to IBKR Mapping - Analysis.docx`):

**Inbound alert fields → meaning**

| Field | Meaning | Status |
|-------|---------|--------|
| `symbol` | Underlying ticker → resolved to `conid` | Derived |
| `alertType` | `entryAlert`/`exitAlert` → side BUY/SELL | Derived |
| `optionType` | Calls/Puts/Straddles → right (C/P); Straddles → 2 legs | Derived |
| `strikeDesc` (entry) | Free text (e.g. "Dec-19 75 Calls C") parsed → strike + trailing right | **Ask client** |
| `strikePrice` (exit) | Clean strike on exits | Derived |
| `alertPrice` (entry) | Reference price — limit vs reference? | **Ask client** |
| `exitN.price` (exit) | Triggered exit-stage price | **Ask client** |
| `expiryDate` | Option contract month (must be future) | Derived |
| `quantity` | base 3 × webhook quantity | Policy (confirm base = 3) |
| `exit1Triggered`/`exit2Triggered` | Prior exit stages already fired | Derived |
| `parent_id` | Links an exit/child alert to its entry | Derived |
| `alert_id` | Used to build the unique client order id | Derived |

**Outbound IBKR order fields**

| Field | Source | Status |
|-------|--------|--------|
| `conid` | resolved via secdef/search + info | Derived |
| `side` | from `alertType` | Derived |
| `quantity` | base 3 × webhook | Policy |
| `orderType` | currently **MKT** | **Ask client** (MKT vs LMT) |
| `price` | `alertPrice` as limit | **Ask client** |
| `tif` | currently **DAY** | **Ask client** (DAY vs GTC) |
| `cOID` | generated `{alert_id}-{leg}-{HHmmss}` (idempotency) | Derived |
| `account` | from `/iserver/accounts` | Config |
| `secType` | **STK** today (no OPTIONS permission) | **Ask client** |

> **P&L:** Not taken from the order response — SO computes P&L itself from captured buy/sell prices.

---

## 6. Open items affecting the workflow

- **Polygon vs SO-DB source** — inbound origin not fully reconciled (§2.1).
- **Filtering parity (A14/A15)** — price ≥ 5 / algo type / symbol / straddle detection not yet in the IBKR handler.
- **Web-app vs API alert mismatch** — under investigation.
- **Staged-exit semantics** — portion vs full-position per stage unconfirmed.
- **Order policy sign-off** — orderType (MKT/LMT), tif (DAY/GTC), limit-vs-reference price pending client decision.
- **OPTIONS permission blocker** — paper account trades STK only until options permission is enabled; production needs IBKR third-party OAuth.
- **Swing/Scalp definitions** — not documented as strategies.

---

*Prepared by Dias.Works for shared understanding of the Sleek Options alert and brokerage-routing workflow. Grounded in existing project files; open points are flagged for client confirmation rather than assumed.*
