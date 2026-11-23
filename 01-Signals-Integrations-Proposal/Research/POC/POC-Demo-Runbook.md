# POC — Live Demo Runbook (curl / IBKR Gateway)

**Project:** Signals Integration (`#SignalsIntegration`)
**Audience:** Client (Sleek Options) — live walkthrough
**Purpose:** Presenter's script for a live curl demo against the IBKR Client Portal Web API, with a fallback to pre-captured evidence.
**Updated:** 15 September 2026 (new USD demo account `DUT132444`)

> **What changed (15 Sep):** the client provisioned a proper **USD-funded demo account** (`DUT132444`, type DEMO, USD 1,000,000 virtual, STK+OPT). The old INR trial (`DUR996658`) and its USD-blocked story are now superseded. The **USD order path now works** — this is the headline.

---

## Scripts (all in `Research\probe-scripts`)

| Script | Purpose | Writes / echoes |
|--------|---------|-----------------|
| `probe-curl.ps1` | Session check (tickle / auth / accounts) + keep-alive | console + `probe-output.txt` |
| `probe-ledger.ps1` | READ-ONLY: account type + funding (auto-detects account) | console + `ledger-output.txt` |
| `probe-snapshot.ps1` | Market data (last/bid/ask/volume) for SYF, HOOD, CCJ, ENPH | console + `snapshot-output.txt` |
| `probe-order-usd.ps1 -Symbol SYF` | **USD order** on US instrument; unique cOID per run; polls status | console + `order-usd-output.txt` |
| `probe-order-status.ps1` | READ-ONLY: order status + positions (use after market open) | console + `order-status-output.txt` |
| `probe-order-inr.ps1 -Symbol INFY` | (legacy) INR/NSE order — mechanics only, from trial-account era | `order-inr-output.txt` |
| `probe-order.ps1` | (legacy) old AAPL/USD order on trial account (rejection evidence) | `order-output.txt` |

> New PowerShell window? Run once: `Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process`
> Run scripts with the `.\` prefix, e.g. `.\probe-curl.ps1`.

---

## 0. What we will and will not demonstrate

| Tier | Scenario | Live? | Status (15 Sep) |
|------|----------|-------|-----------------|
| 1 | Session auth (`authenticated:true`) | ✅ Live | ✅ Pass |
| 1 | Account is USD-funded demo (`DUT132444`) | ✅ Live | ✅ Pass — DEMO, USD 1,000,000 |
| 1 | Market-data snapshot (alert instruments) | ✅ Live | ✅ Pass — last/bid/ask/volume (delayed) |
| 1 | Contract resolution (`secdef/search` → conid) | ✅ Live | ✅ Pass — SYF → NYSE conid 162231797 |
| 2 | **USD order accepted** on US instrument (SYF/NYSE) | ✅ Live | ✅ Pass — `PreSubmitted` + order_id |
| 2 | Idempotency (duplicate cOID rejected) | ✅ Live | ✅ Pass — bonus finding |
| 3 | **USD fill** (executed) | ⏳ market-hours | Pending US open — re-poll to capture |
| 3 | Partial success / failure (Scen. 3 & 4) | ❌ Not live | Discovery/validation item |

> **Fill note:** a submitted order shows `PreSubmitted`/`Submitted` and does **not** fill until the US market is open. Demo the **acceptance** (the proof); capture the **fill** via `probe-order-status.ps1` after open. Fill lifecycle = `POC-Questions.md` C6.

> **Framing for the client:** "The integration works end-to-end against IBKR — including a USD order on a US instrument, on the demo account you provisioned. The only thing pending is the execution fill, which simply waits for US market hours."

---

## 1. Pre-flight checklist (BEFORE the client joins)

Run 15–20 min before the call. **Never improvise a first run in front of the client.**

- [ ] **Gateway running.** From `Research\ibkr-gw`: `bin\run.bat root\conf.yaml` (with `JAVA_HOME` → JDK 21). Leave its window open.
- [ ] **Browser login done.** `https://localhost:5000` → accept cert → log in with the **current client creds** → "client login succeeds".
- [ ] **Session authenticated.** `.\probe-curl.ps1` → confirm current timestamp, `authenticated:true`, account **`DUT132444`**, `isPaper:true`.
- [ ] **Funding confirmed.** `.\probe-ledger.ps1` → confirm **USD 1,000,000**, type **DEMO**.
- [ ] **Snapshot check.** `.\probe-snapshot.ps1` → confirm data for SYF/HOOD/CCJ/ENPH.
- [ ] **Rehearse the USD order.** `.\probe-order-usd.ps1 -Symbol SYF` → confirm SYF resolves to NYSE and order is **accepted** (`PreSubmitted` + order_id).
- [ ] **Keep the session warm.** Sessions time out; re-run `.\probe-curl.ps1` if there's a gap (it keeps the session alive). If it drops, re-login in the browser.
- [ ] **Fallback evidence open** (see §5).

---

## 2. Live demo sequence

### Step A — "Live, authenticated connection to IBKR"
```
.\probe-curl.ps1
```
Point to: `authenticated:true, connected:true`; `"accounts":["DUT132444"]`, `isPaper:true`.
**Say:** "A real, authenticated session against IBKR's Client Portal API — the same model the production integration uses."

### Step B — "The account is USD-funded (the setup we needed)"
```
.\probe-ledger.ps1
```
Point to: type **DEMO**, currency **USD**, cash **1,000,000**.
**Say:** "This is the USD-funded demo account you provisioned — exactly what we need to validate real US-dollar trades."

### Step C — "Live market data for your alert instruments"
```
.\probe-snapshot.ps1
```
Show last/bid/ask/volume for SYF, HOOD, CCJ, ENPH.
**Say:** "These are the instruments from your sample alerts; we pull live quotes for them. Data is delayed on the demo entitlement — a minor point on our questions list."

### Step D — "We place a USD order and IBKR accepts it" *(the headline)*
```
.\probe-order-usd.ps1 -Symbol SYF
```
Show: SYF resolved to **NYSE** (conid 162231797), the order body, and the response — `order_status:"PreSubmitted"` with an `order_id`; the poll shows `Buy 1 SYF Market`, `cashCcy USD`, `0/1` filled.
**Say:** "A live USD order on a US instrument, accepted by IBKR on your demo account. This is the representative path — the exact thing we could not do on the old trial account. The fill executes when the US market opens."

> **Do not promise an instant fill.** Market closed → `PreSubmitted` is the point. Show the fill later via Step F.

### Step E — "IBKR prevents duplicate orders" *(optional, strong point)*
Re-running with the same client order id is rejected: *"Local order ID ... is already registered."*
**Say:** "IBKR dedupes on the client order id — so our integration can safely retry without double-placing. We map each alert to a unique order id." *(The script now auto-generates a unique id per run, so a fresh run still succeeds.)*

### Step F — "Retrieving the fill" *(after US market open)*
```
.\probe-order-status.ps1
```
Show the order flipping to **Filled** and the resulting **position**.
**Say:** "The fill arrives asynchronously once the market opens; we retrieve it by polling order status and positions — this is how the integration confirms execution."

---

## 3. The core message to land

1. **Feasibility is proven end-to-end** — auth, funding, market data, contract resolution, and a **USD order accepted** on a US instrument.
2. **The USD blocker is resolved** — the provisioned demo account works; no more INR fallback.
3. **What remains is normal, not a gap** — the execution **fill** waits for market hours (retrieved async), and the partial-success/failure scenarios are Discovery/validation items.

---

## 4. If a live call fails (recovery)

- **`authenticated:false` / empty / "no bridge"** → session dropped. Re-login at `https://localhost:5000`, re-run `.\probe-curl.ps1`, continue.
- **`503 Service Unavailable` on ledger/positions** → portfolio subsystem warming up; the scripts prime + retry. Just re-run.
- **`"Local order ID ... already registered"`** → duplicate cOID; the USD script now uses a unique id per run, so re-run. (Or frame it live as the idempotency finding — Step E.)
- **HTTP 411** → a POST went out without a body; scripts guard against this.
- **Snapshot fields blank** → explain as a demo market-data entitlement limit (documented question).
- **Anything else odd** → stop live, switch to §5 pre-captured evidence. Don't debug live.

---

## 5. Fallback — pre-captured evidence (keep open)

| Evidence file | Shows |
|---------------|-------|
| `probe-scripts/probe-output.txt` | Authenticated session + account `DUT132444` |
| `probe-scripts/ledger-output.txt` | DEMO account, USD 1,000,000 funded |
| `probe-scripts/snapshot-output.txt` | Live market data for SYF, HOOD, CCJ, ENPH |
| `probe-scripts/order-usd-output.txt` | **USD SYF order accepted** (`PreSubmitted` + order_id) + idempotency reject |
| `probe-scripts/order-status-output.txt` | Order status / positions (fill after market open) |
| `probe-scripts/0831/order-output.txt` | (legacy) USD rejection on the old trial account — historical context |
| `probe-scripts/0831/optionA-output.txt`, `fxlookup-output.txt` | (legacy) trial-account FX block — historical |

Reference narrative: `../IBKR-Raw-Research-Order-Request.md`; results story: `demo/POC-Observations.txt`.

---

## 6. Safety reminders

- Demo/paper account only (`isPaper:true`); **one minimal order (qty 1) per run**; no rapid-fire.
- Answer reply prompts to reach acceptance; do **not** loop-fire orders.
- Stop on any pacing/throttle signal (HTTP 429) and record it.
- Do not display the raw contents of `ibkr-test-ac.txt` on screen (credentials).

---

## 7. POC Results & Conclusion (as of 15 Sep 2026)

Executed live against the IBKR **demo** account `DUT132444` (`isPaper:true`, type DEMO, USD-funded) via curl through the Client Portal Gateway.

### What we proved — live

| # | Capability | Evidence | Result |
|---|-----------|----------|--------|
| 1 | Authenticated API session | `probe-output.txt` — `authenticated:true`, account `DUT132444` | ✅ Proven |
| 2 | USD-funded demo account | `ledger-output.txt` — type DEMO, USD 1,000,000 | ✅ Proven |
| 3 | Market data for alert instruments | `snapshot-output.txt` — SYF/HOOD/CCJ/ENPH (delayed) | ✅ Proven |
| 4 | Contract resolution | SYF → NYSE conid 162231797 (multi-listing handled) | ✅ Proven |
| 5 | **USD order accepted** on US instrument | `order-usd-output.txt` — order_id 1835516928, `PreSubmitted`, USD, NYSE | ✅ Proven |
| 6 | Idempotency | duplicate `cOID` rejected — "already registered" | ✅ Proven |
| 7 | Fill execution | pending US market open (async by design) | ⏳ Deferred |

### The conclusion story (say this)

> "On your provisioned demo account, we proved the full USD path live — authenticate, confirm USD funding, pull market data for your alert instruments, resolve the correct US contract, and submit a USD order that IBKR accepted. IBKR also enforces duplicate-order protection via the client order id, which our integration uses for safe retries. The only step waiting is the execution fill, which simply happens at US market open and is retrieved asynchronously — we capture that with a status poll. In the build, the response scenarios (fills, partial fills, rejections) are also tested with mocked IBKR responses so they aren't gated on market hours."

### Honest caveats
- The USD order is **accepted (PreSubmitted)**, not yet **filled** — fill lands at market open (C6).
- Market data is **delayed/derived** on the demo entitlement (C7).
- Options-contract resolution, straddle fan-out, and staged exits remain **design-phase** (mapping is not built in the POC).
- Demo account — no real money.

### Links
- Context: `POC-Requirements-Context.md` &bull; Tech: `POC-Tech-Requirements.md` &bull; Questions: `POC-Questions.md`
- Endpoints reference: `demo/POC-API-Endpoints.txt` &bull; Results log: `demo/POC-Observations.txt`
- Full IBKR narrative: `../IBKR-Raw-Research-Order-Request.md`
