# Tracker Cell-Ready Responses

**Purpose:** Concise text to paste directly into the `SLK-DWI-Clarification Tracker.xlsx` Response column (and suggested Status / Owner / Response Dt). Ordered to match the sheet rows. Full reasoning: `Consolidated-Responses.md`.

> Copy the **Response** text into each row. Suggested Status/Owner are for your validation.

---

## Sheet 1 — Sleek Options - Clarifications

### Row 1 — Schema / Sample Alerts
**Response:** Schema owner is Chandu (currently travelling) — will provide the authoritative alert schema on return. Shimming to share interim sample alerts/dataset so scenarios can be built meanwhile. Sleek Options developer (in the WhatsApp group; available Sat his time / Sun morning our time) can answer field-level questions async; Bhargav to share developer email. Dias Works to track questions via email, copying Chandu.
**Status:** Open — **Owner:** Sleek Options (Chandu / Shimming / Bhargav)

### Row 2 — Quantity
**Response:** Quantity is **3 per alert** (NOT a multiple of the alert value). Hardcode 3 for now; scaling to multiples of three (6, 12, …) is a future UI-driven feature (user selects the multiple). Pattern is 3/1/1/1: enter 3, then close 1 at each of exit-1, exit-2, exit-3. The production Web API/alert will carry quantity — confirm against Web API documentation. First cut Quantity will be always sent to IBKR as 3.
**Status:** Answered (interim: hardcode 3) — **Owner:** Sleek Options (Bhargav) / Dias Works

### Row 3 — OrderType (MKT vs LMT)
**Response:** Bhargav - OrderType can be configured in the API. Decision to be made when to use MKT and LMT / StopLoss / Relative. 
Shimming - the Relative option. Relative for BUY may get better pricing. 


Order type is set in our alert→IBKR mapping (or the IBKR order), not carried by the alert. Two options under review: (a) Bhargav asked does it mean entry = marketable limit (day)?, exit-1/exit-2 = limit sell, exit-3 = aggressive marketable limit; (b) Shimming's recommendation — use IBKR has **Relative (REL)** as another options that orders for entry and exit (market orders are poor for options due to 10–20% spread; Relative gives higher fill probability and better price than market). Dias Works to analyze and recommend; Shimming to validate/advise per entry/exit;  these business rules are additional Anand to confirm with Chandu
**Status:** Open — **Owner:** Dias Works (analysis) + Shimming + Chandu

### Row 4 — Option details: strikeDesc
**Response:** Bhargav - We need NOT parse `strikeDesc` — it is a human-readable UI description. Use the discrete fields instead: expiry from `expiryDate`, strike price (present on every alert — entry and exit), and option (Call/Put). The trailing letter ("…Calls P/C") in the string is not authoritative and does not block us since we read discrete fields. However, the strikePrice comes from the sleek options website and captured in strikeDesc field. Since the strikeDesc field carries the strikePrice wihtin the string, we may need to parse it. Confirm the authoritative optionType, strikePrice etc field details using the real Alert API/schema and discuss with Vardhan (developer). Anand to get Sleek Options website access from Chandu to view fields.
**Status:** Answered (do not parse; use discrete fields) — **Owner:** Dias Works / confirm w/ Chandu

### Row 5 — expiryDate
**Response:** Use the explicit `expiryDate` field (the expiry shown inside `strikeDesc` is the same value, just displayed). No string parsing. Confirm the exact date format expected by IBKR during mapping.
**Status:** Answered — **Owner:** Dias Works

### Row 6 — TIF
**Response:** TIF = Use **GTC (Good Till Cancelled) for all orders.** If TIF is absent from the alert, default to GTC. No day-order/date handling needed. (GTC has unlimited time to fill; low-volume contracts may fill later.)
**Status:** Answered — **Owner:** Sleek Options (Bhargav) / Dias Works

---

## Sheet 2 — IBKR - Clarifications

### Row C1 — Connectivity (how do we connect)
**Response:** Chosen path: Web API + OAuth (v1.0). TWS ruled out (needs a desktop app running). Current dev connectivity is via the Gateway (browser login once per session). For production/unattended, Sleek Options must request **third-party OAuth access** from IBKR (different from the Web API gateway auth; avoids each user running the gateway). Email sent to IBKR API Solutions as a third-party tech solution provider (asking for SDK/API URL/public keys, unattended + resilient to connection drops); Sleek Options name approved for the request; demo + contact number requested. Awaiting IBKR reply.
**Status:** Open — **Owner:** Dias Works (Anand) + IBKR; Bhargav (account details)

### Row C2 — One account / multiple requests (licensing, performance)
**Response:** As a software provider it is a single license (not one per end user); no known API licensing fee (validate with IBKR). Architecture: cannot use one loop for multiple accounts — each account needs its own loop/session ID on the same endpoint. Web API is ~1–2 seconds per round trip; contract-ID search can exceed a couple of seconds, so cache contract IDs. Design must be asynchronous/simultaneous (Web API accepts simultaneous calls; server must send them concurrently) to scale with users. Performance may need tuning in code + Azure platform depending on the metrics. Performance will be a later area to address.
**Status:** Open (design + IBKR validation) — **Owner:** Dias Works / IBKR

### Row 1 — conID
**Response:** Confirmed — conID resolved via `/iserver/secdef/search` and is usually persistent. It changes only on corporate events: stock split / reverse split, or ETF CUSIP change. Design: cache conID and re-resolve on such events.
**Status:** Answered — **Owner:** Dias Works

### Row 2 — Side (BUY/SELL, open/close)
**Response:** IBKR has only Buy and Sell — there is no open/close flag in the API (open vs close appears only in IBKR activity reports). The 7295/7296 codes are market-data snapshot (day open/close price) fields, not an order flag, and returned no data in the probe test; open/close data is not needed now. 
No sell-to-open/short handling in Phase 1 —  It will be only entry & exits. entry = Buy, exit = Sell. P&L is NOT provided by the order/trade response: track via positions (delayed). 
Bhargav - Sleek Options will compute P&L analytics from captured buy/sell prices, not from the order response.
**Status:** Answered — **Owner:** Shimming / Dias Works

### Row 3 — OrderType (MKT vs LMT) [IBKR side]
**Response:** Same as Sheet 1 Row 3. Order type configured in the API/mapping. Options: marketable-limit scheme (Bhargav) vs Relative/REL (Shimming, recommended — better fills/price than market for options). Analyze and confirm recommendation per entry/exit.
**Status:** Open — **Owner:** Dias Works + Shimming + Chandu

### Row 4 — price (limit)
**Response:** The limit price is populated from `alertPrice` in the alert JSON (and the corresponding exit price for exit alerts). Order type is independent of the price value: market = no price; limit = the concrete alertPrice; relative = a tick above/below market.
**Status:** Answered — **Owner:** Sleek Options (Bhargav) / Dias Works

---

## Sheet 3 — Connectivity Notes (reference; not Q&A rows)

**Notes:** Web API / OAuth 2.0 (IBKR current is v1.0a) — HTTPS only; `private_key_jwt` client auth with signed JWT; OAuth 2.0 in beta. Auth is IBKR-managed: IBKR passes keys; one live login session (cookie-like); a session ID is transferred, not per-transaction; DiasWorks/SleekOptions don't manage encryption. 

---

*Paste Response text into the tracker; validate Status/Owner. Full context: Consolidated-Responses.md.*
