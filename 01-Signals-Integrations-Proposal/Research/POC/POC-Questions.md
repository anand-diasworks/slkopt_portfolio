# POC — Open Questions & Gaps

**Project:** Signals Integration (`#SignalsIntegration`)
**Companion:** `POC-Requirements-Context.md`, `POC-Tech-Requirements.md`
**Purpose:** Single place for gaps surfaced by the POC — to resolve in Discovery / with the client SME. Mapping is **design-phase**; every mapping gap is a question here, not built.
**Date:** 8 September 2026
**Status:** Open

---

## A. Alert Data → IBKR Order Gaps (design-phase mapping questions)

The sample alert (`Research/data/Alert.JSon`) is a trading *intent*, not a complete order. These are the fields/decisions needed to turn an alert into a valid IBKR order. (Full analysis: `Research/Alert-to-IBKR-Mapping-Analysis.md`.)

| # | Question | Why it matters |
|---|----------|----------------|
| A1 | **Quantity / position size** — where does it come from (fixed lots, % capital, per-alert)? Not present in the alert. | IBKR requires quantity; order cannot be built without it. |
| A2 | **Side (BUY/SELL)** — confirm entry = BUY-to-open, exit = SELL-to-close. Any short/write cases? | Currently only inferable from `alertType`; wrong side is a material error. |
| A3 | **Order type + limit/market + tif** — is `alertPrice` / `exit.price` an execution limit or reference only? | Not specified in the alert; affects fills. |
| A4 | **Option right conflict** — `optionType` (e.g. `"Calls"`) vs the trailing `C`/`P` in `strikeDesc` disagree in some records. Which field is authoritative? | Data-integrity risk; wrong right on an option order is a material error. |
| A5 | **`strikeDesc` parsing** — is there a fixed/guaranteed grammar for the free-text entry strike (`"Dec-19 75 Calls P"`)? | Entry strike must be parsed reliably; fragile if format varies. |
| A6 | **Entry vs exit schema difference** — entries use free-text `strikeDesc`; exits use discrete `strikePrice`. Confirmed intentional? | Mapper needs two parse paths. |
| A7 | **Straddle expansion** — one alert → two legs (call + put). Two independent orders or a combo? Behaviour if one leg fails? | Fan-out + partial-fill handling. |
| A8 | **Staged exits** (`exit1/2/3`, `exitNTriggered`) — what proportion does each stage close? How is remaining quantity known? | Requires position state tracking. |
| A9 | **Position / parent correlation** — is the parent of a dip/straddle always previously received? How are exits matched to the open position? | Exits need stateful correlation via `parent_id` / `alert_id`. |
| A10 | **Idempotency** — should `alert_id` map to a client order id (`cOID`) to dedupe on retries? | Avoid duplicate orders. **CONFIRMED viable (15 Sep):** IBKR rejects a re-used `cOID` — "Local order ID ... is already registered." So `cOID` is a reliable dedupe/idempotency key; map `alert_id` → `cOID`. |
| A11 | **Trade filters** — does every alert auto-trade, or only certain `riskLevel`s / symbols / market hours? | Auto-trading policy. |
| A12 | **Account** — which funded IBKR account are orders placed under (config)? | Required order field. |
| A13 | **Defined, versioned ingest schema (semantic)** — can the client provide field meanings (authoritative right, side convention, price semantics, strike/expiry formats, straddle/staged-exit representation)? | Single biggest lever on mapping accuracy; needed before build. |
| A14 | **IBKR default vs required per field** — for each missing/ambiguous field, does IBKR reject or accept a default? (To test live in Discovery, defaults client-approved.) | Determines what the schema must supply vs what IBKR tolerates. |

---

## B. Client-Facing Questions (environment, stack, access)

| # | Question | Context |
|---|----------|---------|
| B1 | **Client .NET version / target framework** — what .NET version does the SleekOptions platform run (e.g. .NET Framework 4.x vs .NET 6/8)? | The build stack must match; unknown today. Affects libraries, hosting, and our dev environment setup. |
| B2 | **Our dev environment** — we do **not** have a .NET environment running yet for this project. Confirm target so we provision correctly. | POC used curl/PowerShell; production is .NET. |
| B3 | **Valid IBKR dev/test account** — the current paper account (`DUR996658`) is INR-funded with USD/Forex blocked; a happy-path USD fill is not achievable. Can the client provision (or fund) a **USD-based paper account with US-market permissions**? | Needed to observe a successful fill, reply-confirm chain, and P&L payload shape. Proof-of-need demonstrated by the POC. |
| B4 | **IBKR account ownership & credentials** — who owns the production trading account and provisions permissions/currency? | Account setup is a client responsibility (integration runs against the accepted setup). |
| B5 | **Sample alert validity** — is `Alert.JSon` representative and current, or will the real feed differ? Any additional alert types beyond the 5 sampled? | The sample "may not be valid / has gaps." |
| B6 | **Market-data entitlements** — will the trading account have market-data subscriptions, or is snapshot data limited/off-platform? | Affects the snapshot path and any price-based logic. |
| B7 | **Hosting / deployment target** — where does the integration run (Azure per existing platform)? Any constraints for the Gateway/OAuth auth model? | Auth model (Gateway session vs OAuth 2.0) may change per environment. |

---

## C. POC-Specific / Technical Open Items

| # | Question | Context |
|---|----------|---------|
| C1 | **Market-data snapshot fields** — exact `fields` codes and whether a subscription is required on the paper account. | Confirm live; record limitations. |
| C2 | **Option-contract resolution** — the full chain (`secdef/search` → `secdef/strikes` → `secdef/info`) is deferred to design; POC resolves underlying only. | Out of POC scope; flagged for Discovery. |
| C3 | **Auth model at build time** — IBKR is consolidating under OAuth 2.0; Gateway session works today. Re-confirm recommended surface at build. | From `IBKR-Trigger-Research.md`. |
| C4 | **Rate-limit / pacing behaviour** — not tested in this POC (safety). Confirm during the funded build. | Deferred to avoid account-flag risk. |
| C5 | **Snapshot semantics** — confirm "snapshot for open/close info" = market-data open/close/last quote for the instrument (this POC), not position/portfolio state. | Scope confirmed as market-data snapshot. |
| C6 | **Order fill lifecycle & status timing** — a submitted order returns an `order_id` immediately (`order_status:"Submitted"`), but `/iserver/account/orders` can lag (returned empty right after submit), and a market order may not fill until the market is open. How should the integration **poll/confirm fill status** (endpoint, retry cadence, terminal states) and handle **market-hours** dependence? | Observed in POC INR probe (11 Sep): order accepted with `order_id 1878854370`, status list empty on immediate check, position not yet reflected. **Design consideration — validate post-Discovery** against a properly funded/permissioned account. |
| C6.1 | **Response comes in two phases** — (1) *submission-time* (synchronous): `order_id` + Submitted/PreSubmitted / reply-prompt / reject, available any time incl. market-closed; (2) *execution-time* (asynchronous): the actual fill, arriving later when the market executes. Design must **store the order_id at submit and reconcile the fill asynchronously** — not expect the fill in the submit response. | Directly answers "how do we receive the response when the market is closed." Submission testable any time; fill is a later event. |
| C6.2 | **Fill retrieval mechanism** — polling (`GET /iserver/account/orders`, `/iserver/account/order/status/{orderId}`, `/portfolio/{acct}/positions/0`) vs. IBKR **WebSocket** push for order/execution updates. Which does the production integration use? | Polling is simplest; WebSocket is lower-latency/event-driven. Design decision for build. **Observed 15 Sep (HOOD, market open):** even in-hours the fill is async — POST returned `Submitted` immediately, but the fill only appeared on the 2nd status poll (~seconds later; 1st poll was empty). So the fill is **always** retrieved separately, never in the submit response. **Design detail: poll until a terminal state (Filled/Cancelled/Rejected) with a timeout — not a fixed number of retries** (the POC's fixed 3-poll loop happened to catch it, but a slower fill could still be `Submitted` at the last poll). |
| C6.3 | **Extended-hours policy** (`outsideRTH`) — do Sleek Options alerts trade only in regular US market hours, or also pre/post-market? Affects when orders fill and how the integration flags them. | SME confirm. Also a lever for dev testing outside regular hours. |
| C6.5 | **US market hours & timezone handling** — US regular session is **9:30–16:00 US Eastern**, which alternates **EDT (UTC−4, ~Mar–Nov)** and **EST (UTC−5, ~Nov–Mar)** with daylight saving. Orders placed outside hours rest (e.g. `PreSubmitted`) until open. Design must **derive market hours from the US Eastern zone with DST awareness — do NOT hardcode a fixed UTC offset** (it would be wrong for half the year), and must account for **US market holidays**. Relevant for order timing, fill expectations, and any scheduling/monitoring. | Observed 15 Sep: SYF order placed in the afternoon (IST) rested `PreSubmitted` because the US market was closed (US open ≈ 19:00 IST during EDT). Design consideration for build. |
| C6.6 | **Reply/confirmation prompts on submit** — an order POST may return a **warning/question prompt** (a reply `id` + message + Yes/No options) instead of an `order_id`. Must be answered via `POST /iserver/reply/{id}` `{"confirmed":true}` (possibly a chain) before the order is accepted. Design must detect a prompt vs an acceptance and decide **auto-confirm vs escalate** per warning type. | **Observed 15 Sep (HOOD SELL):** prompt `o354` "submitting an order without market data … Are you sure?" — confirmed, then accepted+filled. Tied to no live market-data subscription on the demo (C7); prompt set may differ with real-time data entitled. Note: SELL-side proven end-to-end (round-trip close, realized P&L SYF −1.60 / HOOD −3.90). |
| C6.7 | **Positions/P&L are eventually-consistent** — after a fill, order **status** reflects `Filled` immediately, but `/portfolio/{acct}/positions` (position qty, `realizedPnl`) can **lag** and briefly show stale values. Design: treat **order status as the source of truth for fill state**; reconcile positions/P&L on a slight delay. | **Observed 15 Sep:** right after the SYF SELL, positions still showed SYF=1/realizedPnl=0; settled to 0/−1.6 minutes later. |
| C6.4 | **Dev/test strategy for fills without live market** — test the two phases separately: submission tested any time (live), fill tested by polling stored order_id after open; and use **mocked/recorded IBKR responses** (Filled / PartiallyFilled / Rejected / Cancelled) to test Response Processing for Scenarios 1–4 repeatably without market-hours dependence. Live calls validate integration; mocks validate logic. | Removes market-hours as a blocker for the .NET build's test suite. |
| C7 | **Snapshot field coverage** — `31` (last), `84` (bid), `86` (ask), `87` (volume) populate on this paper account; requested `7295` (open) / `7296` (close) did **not** return, and data is flagged delayed/derived (`6509:"DB"`). Confirm correct field codes and whether real-time (vs delayed) market data is entitled on the target account. | Observed in POC snapshot probe (11 Sep). Design/validation item; delayed data is acceptable for POC. |

---

## D. Resolved / Decided (for reference)

- **API choice:** Client Portal Web API via local Gateway (REST) — chosen for the spike.
- **Currency principle:** provision the account in the instrument's currency (USD→USD); no runtime FX conversion in Phase 1.
- **Request mechanics:** auth → resolve conid → submit → reply → status is **proven** (Scenario 2 rejection observed).
- **POC order attempt:** **pursue a positive fill where achievable** (same-currency INR instrument on the current account); a **negative** (USD rejection/failure) is the acceptable **fallback** only if a positive is not achievable.
- **USD dev/test account (B3 / dependency #6): SATISFIED (15 Sep).** Client provisioned demo account `DUT132444` — type DEMO (paper), base USD, USD 1,000,000 virtual buying power, STK+OPT permissions. USD order on SYF (NYSE) was **accepted** (PreSubmitted); fill pending US market open. The trial-account funding blocker is resolved.
- **Idempotency (A10): CONFIRMED** — IBKR rejects duplicate `cOID`; use it as the dedupe key.
