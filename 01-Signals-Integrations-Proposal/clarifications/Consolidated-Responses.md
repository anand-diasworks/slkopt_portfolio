# SLK–DWI Clarification Tracker — Consolidated Responses

**Project:** Signals Integration (`#SignalsIntegration`)
**Source:** `SLK-DWI-Clarification Tracker.xlsx` (Sleek Options / IBKR / Connectivity tabs) + meeting transcript `Sleek Options _ Signals Integration - Meeting.vtt`
**Purpose:** Detailed, consolidated responses expanded from the meeting conversation — for review/validation before updating the tracker manually.
**Participants (meeting):** Anand Vardhan (Dias Works — PM), Dinesh Vemana (Dias Works — lead dev), Prasanna (Dias Works — coordinator), Bhargav Kandula / "Vardhan" (Sleek Options), Shimming He / "Chinni" (Sleek Options SME), Chandu (Sleek Options — absent, travelling; owns schema/UI).

> Note: entries below reflect what was actually said in the call. Items still needing a document/artifact or a person's follow-up are flagged **[Action]**. Where the transcript revised an earlier shorthand note, it is marked **[Updated from shorthand]**.

---

## A. Sleek Options — Alert Structure Clarifications

### SLK-1 — Alert schema & sample alerts
**Question:** Full alert schema + real sample alerts covering the combinations (primary entry, dip entry, straddle, staged exits 1/2/3).

**Consolidated response (from call):**
- **Schema owner is Chandu.** He is travelling; will provide the accurate schema once he is back / on the ground. Anand will work closely with Chandu on the schema.
- **Shimming may have samples / a larger dataset** he received earlier and can share in the interim ("more than a couple of samples") — enough to build scenarios and code against until the formal schema arrives. He wasn't certain it qualifies as a formal schema, but agreed to search and share.
- **The Sleek Options developer** can answer field-level questions; the developer is **in the WhatsApp group**, and Bhargav will share the developer's email. Developer availability is limited — only around **Saturday (his time) / Sunday morning (our time)**; questions can be posted async.
- Anand will **track questions via email**, copying Chandu.

**[Action]** Chandu → provide schema. Shimming → share sample dataset in the interim. Bhargav → share developer email. Dias Works → post field questions async + track via email.

---

### SLK-2 — Quantity (how much to trade)  **[Updated from shorthand]**
**Question:** Alert has no quantity. Is it "multiples of 3" (e.g. alert 10 → 30)? Where does the base come from; caps?

**Consolidated response (from call):**
- **Correction to the earlier note:** it is **quantity = 3 per alert**, **NOT a multiple of the alert value.** Bhargav: *"use quantity as three, not multiple of three… you always get buy 3, three quantity for each alert."*
- **Hardcode 3 for now.** Scaling to multiples of three (6, 12, …) is a **future feature driven from the UI**, where the user selects the multiple.
- **Pattern "3, 1, 1, 1"** = **enter 3** on the entry, then **close 1 at each of exit-1, exit-2, exit-3** (the three staged exits sum back to the 3 opened). Bhargav noted variations are possible (e.g. "4" as 2/1/1), with trade-offs, but **for simplicity: 3 in, 1+1+1 out.**
- **Where the base number comes from at production:** the real Sleek Options Web API/alert *will* carry quantity ("when you look into the actual API, it will have everything"). Not visible in the current sample. To be confirmed against the API documentation.

**[Action]** Dias Works → hardcode qty 3 (pattern 3/1/1/1) for now. Vardhan/Chandu → provide Web API documentation so the production quantity source is confirmed. Future: UI-driven multiples.

---

### SLK-3 / IBKR-3 — Order Type (MKT vs LMT vs Relative)  **[Updated from shorthand]**
**Question:** Alert has no order type. Market vs Limit? If Limit, where does price come from?

**Consolidated response (from call):**
- **Order type is set in the mapping to IBKR (in our API/converter or the IBKR order), not carried by the alert.** We convert the alert JSON → IBKR order and populate the order-type attribute ourselves.
- **Chandu's proposed logic (shared in the WhatsApp group snippet):** entry = **marketable limit (day)**; exit-1 and exit-2 = **limit sell**; exit-3 = **marketable limit / aggressive marketable limit**. Rule of thumb Bhargav gave verbally: *market for entries, limit for exits* — but to be finalized against the recommendation.
- **Shimming's strong recommendation:** use **Relative (REL) orders** — an IBKR-specific order type. A relative buy places one tick above the bid/ask and auto-adjusts (adds a tick) until filled; it gives a **higher fill probability than a plain limit and a better price than market.** He said **market orders never work well for options** because the spread can be **10–20%**, so a market order loses that on each trade.
  - Caveat: a relative order may **not execute immediately** (still limit-like) — there's a chance the price moves away; but generally better than waiting.
  - **Relative works for both entries and exits** and can replace market orders.
- **Decision:** analyze and pick between Chandu's marketable/limit scheme and Shimming's Relative recommendation; Shimming (trading expert) to advise which is better per entry vs exit. This adds business logic — confirm with Chandu.

**[Action]** Dias Works → analyze order-type options (marketable-limit vs Relative) and bring back a recommendation. Shimming → advise best type for entry vs exit. Chandu → confirm business rules.

---

### SLK-4 — Option details: `strikeDesc`  **[Updated from shorthand]**
**Question:** `strikeDesc` = e.g. `"Dec-19 75 Calls P"`. What does it mean? Why "Calls" + "P"? What do we send to IBKR?

**Consolidated response (from call):**
- **Do NOT parse `strikeDesc`.** Bhargav was explicit: *"you don't need to parse that… it already gives the expiry, it has everything… I don't think you should parse it."* The string is a **human-readable description** shown on the Sleek Options UI; the actual values needed are available as **discrete fields**:
  - **Expiry** → `expiryDate` field.
  - **Strike price** → present as a discrete field on **every** alert (entry and exit). Bhargav: *"every alert will have a strike price."* (The `75` in the string is the strike.)
  - **Right (Call/Put)** and **risk level** are separate fields / selections.
- The trailing letter ambiguity (`…Calls P` vs `…Calls C`): Bhargav wasn't certain why the string shows "C" vs "P" (speculated "P for Primary"); **but since we do not parse the string, this ambiguity does not block us** — we read the discrete `optionType`/right and strike fields instead. **[Confirm]** the authoritative right field name on the real API.
- Anand to get **access to the Sleek Options website** (production) from Chandu to see the alert fields directly; the UI columns map to symbol, expiry, strike, calls/puts, alert price, peak price, latest price, risk level (dip-40 / dip-70).

**[Action]** Dias Works → read discrete fields (expiry, strike, right); do not parse `strikeDesc`. Chandu → grant Sleek Options website access. Confirm the authoritative option-right field on the real API/schema.

---

### SLK-5 — `expiryDate`
**Question:** Relationship between the expiry in `strikeDesc` and the explicit `expiryDate`.

**Consolidated response (from call):**
- Use the **explicit `expiryDate` field** (the December-19 in the string is the same expiry, just shown in the description). No parsing of the string needed. Resolved together with SLK-4.

**[Action]** Confirm `expiryDate` format expected by IBKR during mapping.

---

### SLK-6 — TIF (Time in Force)
**Question:** Alert has no TIF (DAY vs GTC). Specified by Sleek Options or default?

**Consolidated response (from call):**
- **TIF = GTC (Good Till Cancelled) for everything.** Bhargav: *"he always is GTC only… if you don't have TIF, take it as GTC for everything."* No date/day order needed.
- Rationale discussed: GTC has unlimited time to fill; a low-volume contract may take longer to fill, and someone has to trade at that price — GTC ensures it fills that day or later when volume/price allows.

**Status:** **Answered — GTC default for all orders.**

---

## B. IBKR — Payload / API Clarifications

### IBKR-C1 — Connectivity (SDK vs hosted URL vs gateway) & auth model
**Question:** How do we connect — SDK, URL, or run-a-gateway? What auth?

**Consolidated response (from call):**
- **Chosen path: Web API + OAuth (v1.0).** TWS was ruled out — it's oriented to human traders and needs a **desktop application running in the background**. Web API is the fit.
- **Current dev connectivity is via the Gateway:** start the gateway, log in through the browser once, and that session allows placing requests until it drops.
- **For production (unattended):** **Bhargav/client must request third-party OAuth access from IBKR.** This is **different from the Web API gateway auth** we use now. Without third-party OAuth, everyone would have to install/run the gateway software on their own machine. Shimming flagged authentication as the key thing to get right; the design (per Bollapragada/Chandu) wants **centralized control trading many accounts.**
- **Email sent to IBKR API Solutions** as a *third-party tech solution provider*, asking for: available API solutions, whether there's an **SDK / API URL / public keys**, to run **authenticated, unattended, continuous** (resilient to connection drops). Bhargav approved using the **Sleek Options name** in the IBKR request, and offered account details/help. Anand also asked IBKR for a **demo** and a contact number.

**[Action]** Dias Works → pursue IBKR reply; obtain third-party OAuth details. Bhargav → provide account details/support for the IBKR request; Sleek Options name approved for use.

---

### IBKR-C2 — One account / multiple requests, licensing & performance
**Question:** Can one license/account serve multiple requests (multiple end-user accounts)?

**Consolidated response (from call):**
- **Licensing:** as a **software provider it is a single license** (not one per end user). Bhargav: not everyone has their own license — as a third-party software provider you serve multiple users under that model. **No known licensing fee** for the API (Shimming: none he's aware of; Bhargav: unlikely). To validate with IBKR.
- **Architecture — one loop/session per account:** Shimming: you **cannot run a single loop making requests to multiple accounts.** Each account is managed by a **separate loop with its own session ID**; that ID only operates on that account. It's the **same API/endpoint/URL**, just different session IDs. As users grow, this becomes a **big server operation.**
- **Performance:** Web API is **not fast for real-time** — roughly **1–2 seconds per round trip** for an order. **Contract-ID search can take more than a couple of seconds**, so **cache contract IDs** (per the primary account) to speed things up.
- **Scaling / concurrency:** looping accounts sequentially would multiply the delay (e.g. 100 users × 1–2s). Must design **asynchronously / simultaneous requests**; the Web API **can accept simultaneous calls**, but the **server/service must be architected** to send them concurrently. Bhargav noted 1–2s matters less on entry but more on exit — can be fine-tuned in logic. Performance detail deferred to architecture/design (some in code, some via the Azure platform).

**[Action]** Dias Works → design async, one-session-per-account architecture; cache contract IDs; plan for scale (Azure). Confirm licensing/fees + concurrency limits with IBKR.

---

### IBKR-1 — `conID` (contract ID)
**Question:** conID from `/secdef/search` — confirm stability.

**Consolidated response (from call):**
- Confirmed: conID from `/iserver/secdef/search`; it is **usually persistent/stable.**
- **Changes only on corporate events:** **stock split / reverse split**, or an **ETF CUSIP change** (e.g. ownership transfer). Otherwise stable.
- The POC observed real contracts resolving even in the lower environment; conID should not differ between our working (paper) and production environments (to keep noting).

**Status:** **Answered.** Design: resolve via `secdef/search`, **cache**, re-resolve on split/CUSIP events.

---

### IBKR-2 — Side (BUY/SELL) and open/close  **[Updated from shorthand]**
**Question:** Is entry always BUY-to-open and exit always SELL-to-close? Any short / sell-to-open?

**Consolidated response (from call):**
- **IBKR has NO open/close flag — only Buy and Sell.** Shimming: *"as far as IBKR is concerned, I don't think they have open or close… there is just buy and sell."* Open vs close is distinguished only in IBKR's **activity reports**, **not** in the API/order.
- The `7295 / 7296` codes (open/close) are **market-data snapshot** fields (day's open/close price), **not** an order open/close flag — and they **did not return data** in the probe. Bhargav confirmed **open/close data is not needed at this point** (maybe future).
- **Sell-to-open / short:** not documented and no public use cases found; treated as **not required** for Phase 1 (business-side confirmation implied). Effectively: **entry = Buy, exit = Sell.**

**[Action]** Proceed with Buy (entry) / Sell (exit); no short handling in Phase 1. Confirm explicitly with business if any short/sell-to-open case ever applies.

---

### IBKR-2b — P&L reporting  **[Updated from shorthand]**
**Question:** IBKR returns P&L on a sell response — is that reliable?

**Consolidated response (from call):**
- **P&L is NOT provided by the order/trade.** Shimming: *"the order doesn't tell you about P&L… you have to track the position."* Even though a value appears in the response, **P&L must be obtained from positions**, and it is **largely delayed** (depends on market data).
- **Client decision (Bhargav):** Sleek Options will **compute analytics themselves** from the captured **buy price and sell price** at close — *"we don't need to wait and get from IBKR on those."* If IBKR throwing extra values makes the research/response more complicated, we ignore them and use the basic captured data.
- **Design takeaway:** capture buy/sell fill prices and position close; do our own P&L analytics; don't rely on the order response's P&L. (Consistent with the POC finding that order **status/positions** are the source of truth, and positions are eventually-consistent.)

**[Action]** Dias Works → persist fill prices (buy/sell) and closed positions; derive P&L analytics internally; do not depend on order-response P&L.

---

### IBKR-4 — `price` (limit price)
**Question:** For a LMT order, what goes in the limit `price`? Execution or reference?

**Consolidated response (from call):**
- **Limit price = `alertPrice` from the alert JSON.** Bhargav: the alert already gives the price to buy at and the price to exit at — *"we gave only the price already… alert prices."* When placing a limit (or relative) order, populate the price from the alert's `alertPrice` (entry) and the corresponding **exit price** (exit alerts).
- Order **type** is independent of the price value: market = no price; limit = the concrete alertPrice; relative = a tick above/below the market price.

**Status:** **Answered.** Limit/relative price sourced from `alertPrice` (and exit price for exits).

---

## C. Connectivity Notes (reference, from call + tab)

- **Web API / OAuth 2.0 (v1.0):** all requests over **HTTPS**; **`private_key_jwt`** client auth with a **signed JWT**; OAuth 2.0 currently **beta** (expect upgrades).
- **Auth is largely IBKR-managed:** IBKR passes **keys**; there is **one live login session** (cookie-like), recognized by the server; the **session ID is what's transferred, not per-transaction**. Shimming: *"that authentication part is not your concern… it's only a session ID… you can only have one session."* Bhargav: if IBKR manages it, we don't need to manage encryption ourselves.
- **JRE/runtime dependency:** open question whether the runtime needs JRE for JWT — Shimming didn't recall offhand. **[Confirm]** with IBKR (also relates to whether the gateway must run vs pure OAuth).
- **IBKR API Solutions contact:** `api-solutions@interactivebrokers.com` — provide Firm Name, Firm Type (we used **Third-Party tech solution provider**), API services (Trading, Portfolio, Reporting), intended usage. Email sent.

---

## D. Summary — Answered vs Still Open

| Ref | Topic | State (post-meeting) |
|-----|-------|----------------------|
| SLK-1 | Alert schema & samples | Open — Chandu to provide schema; Shimming interim samples; dev email via Bhargav |
| SLK-2 | Quantity | **Answered** — qty **3** per alert (not multiple); pattern 3/1/1/1; hardcode now, UI multiples later |
| SLK-3/IBKR-3 | Order type | Open — Relative (Shimming) vs marketable-limit scheme (Chandu); analyze + confirm |
| SLK-4 | strikeDesc / option right | **Answered** — do NOT parse; use discrete fields (expiry, strike, right); confirm right-field name |
| SLK-5 | expiryDate | **Answered** — use explicit `expiryDate` field |
| SLK-6 | TIF | **Answered** — GTC for everything |
| IBKR-C1 | Connectivity / OAuth | Open — third-party OAuth request pending IBKR reply |
| IBKR-C2 | Multi-account / licensing / perf | Partly — single provider license; 1 session/loop per account; ~1–2s/txn; cache conIDs; async design; validate w/ IBKR |
| IBKR-1 | conID | **Answered** — stable; changes on split / ETF CUSIP |
| IBKR-2 | Side / open-close | **Answered** — only Buy/Sell; no API open-close flag; no short in Phase 1 |
| IBKR-2b | P&L | **Answered** — not from order; client computes from buy/sell prices |
| IBKR-4 | Limit price = alertPrice | **Answered** — from `alertPrice` (and exit price) |

---

## E. Action Items (owners from the conversation)

| # | Action | Owner | Linked ref |
|---|--------|-------|------------|
| 1 | Provide the **authoritative alert schema** (once back from travel) | **Chandu** | SLK-1, SLK-4 |
| 2 | Share **interim sample alerts / dataset** to build scenarios | **Shimming** | SLK-1 |
| 3 | Share the **Sleek Options developer's email** (dev is in the WhatsApp group) | **Bhargav** | SLK-1 |
| 4 | Provide **Web API documentation** (confirms quantity source & fields at production) | **Vardhan/Bhargav → Chandu** | SLK-2, SLK-4 |
| 5 | Grant **Sleek Options website (prod) access** to view alert fields | **Chandu** | SLK-4 |
| 6 | **Hardcode quantity = 3** (pattern 3/1/1/1); plan UI-driven multiples later | **Dias Works (Dinesh)** | SLK-2 |
| 7 | **Do not parse strikeDesc**; map from discrete fields (expiry/strike/right) | **Dias Works (Dinesh)** | SLK-4, SLK-5 |
| 8 | **Analyze order-type**: Relative (REL) vs marketable-limit per entry/exit; bring recommendation | **Dias Works** + **Shimming** (advice) + **Chandu** (business rules) | SLK-3/IBKR-3 |
| 9 | Map **limit/relative price from `alertPrice`** (and exit price) | **Dias Works (Dinesh)** | IBKR-4 |
| 10 | Set **TIF = GTC** on all orders | **Dias Works (Dinesh)** | SLK-6 |
| 11 | Capture **buy/sell fill prices + positions**; derive P&L internally (don't rely on order P&L) | **Dias Works** | IBKR-2b |
| 12 | **conID caching**; re-resolve on split/CUSIP events | **Dias Works** | IBKR-1 |
| 13 | Pursue **IBKR third-party OAuth**, SDK, demo, contact number | **Dias Works (Anand)** | IBKR-C1 |
| 14 | Provide **IBKR account details / support**; Sleek Options name approved for the request | **Bhargav** | IBKR-C1 |
| 15 | Design **async, one-session-per-account architecture** (~1–2s/txn, caching, Azure scale) | **Dias Works** | IBKR-C2 |
| 16 | Validate **licensing/fees + concurrency limits** with IBKR | **Dias Works** (via IBKR) | IBKR-C2 |
| 17 | Confirm **JRE/runtime dependency** for JWT / gateway-vs-OAuth | **Dias Works** (via IBKR) | Connectivity |
| 18 | Post field-level questions **async to the developer**; track via email, copy Chandu | **Dias Works (Anand)** | SLK-1 |

---

## F. Logistics / cadence (from the call)
- **Developer availability:** Saturday (his time) / **Sunday morning (our time)** — post questions async meanwhile.
- **Follow-up meeting:** planned around **Saturday night (our time) / Sunday**, including Vardhan; **Shimming not required** for that one. Anand to send a note of questions before meeting.
- **Naming with IBKR:** Sleek Options name approved for the IBKR API Solutions request.

---

*Prepared from the meeting transcript + tracker for review. Validate before finalizing the tracker Response columns. Names transcribed from the call: "Vardhan" and "Bhargav Kandula / Mallikarjun" refer to the same Sleek Options contact; "Chinni" = Shimming He.*
