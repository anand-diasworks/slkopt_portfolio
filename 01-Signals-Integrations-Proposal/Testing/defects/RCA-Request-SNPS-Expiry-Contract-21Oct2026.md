# RCA Request — SNPS Expiry / Contract Discrepancy (21 Oct 2026)

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Raised:** 21 October 2026
**Prepared by:** Dias.Works
**Status:** Open — investigation required (internal analysis, then working session with Chandu / Vardhan)
**Environment:** IBKR **paper** account `DUR292360` (user `bxbctv878`), gateway `https://localhost:5000/v1/api`

**Sources:**
- `DevSrvr-alerts-21Oct2026.txt` — DB entries of alerts received from the Sleek Options webhook, the payload prepared for IBKR, and the Anand–Bhargav chat.
- `IBKR-Daily-Test-Report-21Oct2026.html` — Dinesh's test report (alerts triggered + IBKR execution).

---

## 1. Summary of Observations

- The IBKR option order flow worked **end to end on the paper account** — a single-leg BUY Put for **SNPS** was placed and **Filled @ 7.60** (order id `141053591`, conid `920239556`). This part is a success.
- A **discrepancy was observed on the expiry date** of the traded SNPS contract:
  - **Sleek Options alert + prepared payload + test report** all state expiry **2026-10-30** (Oct 30).
  - **IBKR Orders & Trades tab** displays **Oct 23 '26** (per Bhargav, this is the expiry date).
- Symbol, strike, and option right are **identical** across all sources (SNPS / 450 / Put). The divergence is **only** on expiry.
- **Anand's note:** both dates fall on a Friday, so neither is an "invalid" expiry; flagged for clarification.
- **Bhargav's response:** treats these as **two different contracts** and asked for a root cause; separately raised that **API alerts should match the SO website** and suspects a **filtering-logic discrepancy** between the web app and the API alerts.

> **Why this matters:** for options, **expiry is part of the contract identity**. SNPS 450 Put (Oct-30) and SNPS 450 Put (Oct-23) are two different, separately tradeable contracts with different conids. If the fill is genuinely Oct-23 while the alert intended Oct-30, a different contract was traded — this is a real position error, not a cosmetic display issue, and must be ruled in or out definitively.

---

## 2. RCA — What to Investigate

Ordered by priority / decisiveness.

### 2.1 Decisive check — true expiry of the filled conid
- Query IBKR `secdef` for conid **`920239556`** (`/iserver/secdef/info` or contract detail) and read back the **actual expiry / maturity date**.
- The conid is the **source of truth** for what was traded.
  - **If conid expiry = 2026-10-23** → the integration's contract resolution selected the **wrong expiry**; this is a **real contract-selection defect** (highest impact).
  - **If conid expiry = 2026-10-30** → the correct contract was traded; the IBKR tab reading / column is the source of confusion (proceed to 2.3).
- **Owner:** Dias.Works (Dinesh) · **When:** internal, before the working session.

### 2.2 SO website vs API alert — do they match?
- For the **same SNPS signal on 21-Oct**, compare the **expiry the SO website displays** against the **expiry carried in the API alert payload** (`2026-10-30`).
  - If the website shows a **different** expiry than the API payload → the divergence is **upstream in Sleek Options** (alert generation / filtering), before the alert reaches the integration; the integration faithfully traded its given input.
  - If the website and API payload **match** (both Oct-30) → the alert input was correct and attention returns to contract resolution (2.1) or display (2.3).
- Addresses Bhargav's concern that "API alerts should match the SO website" and the suspected **filtering-logic discrepancy**.
- **Owner:** Sleek Options (Vardhan / Chandu) with Dias.Works · **When:** working session.

### 2.3 IBKR Orders & Trades tab — what date is being shown
- Confirm the **exact column/field** the IBKR tab is displaying as "Oct 23 '26" — verify it is the **option expiry** and not another date field (e.g. last-trade-date or a formatting artefact).
- Note: 21-Oct-2026 is a **Wednesday**, so "Oct 23" is **not** the trade date (that was 21-Oct) — a plain trade-date misread is unlikely, but the column label must be confirmed.
- **Owner:** Dias.Works + Sleek Options (review together) · **When:** working session.

### 2.4 Is the filtering / resolution logic correct — working session
- Review the **contract-resolution logic**: does it match on symbol + strike + right **and the exact expiry** from the payload, or could it fall back to the **nearest weekly** (which would land on Oct-23)?
- Review the **filtering logic** parity between the SO web app and the API alert path (Bhargav's point) — confirm the same rules drive both so outputs match.
- **Requires a working session with Chandu / Vardhan after internal analysis** (2.1–2.3 completed first so the session starts from evidence, not speculation).
- **Owner:** Dias.Works + Sleek Options (Chandu / Vardhan) · **When:** scheduled working session.

---

## 3. Detailed Analysis

### 3.1 Source data for the SNPS trade

From the DB payload (`DevSrvr-alerts-21Oct2026.txt`):
```
alert_id:        c087b3ac-246b-4900-b2fc-edfc02f25c13
symbol:          SNPS
optionType:      Puts
riskLevel:       Primary
strikeDesc:      "Oct-30 450 Puts P"
alertPrice:      10.2000
expiryDate:      2026-10-30
alertDate:       2026-10-21 13:33:53
underlyingPrice: 454.4688
account_id:      DUR292360
routed_to:       https://localhost:5000/v1/api
status:          SUCCESS
```

From the IBKR test report (`IBKR-Daily-Test-Report-21Oct2026.html`):
```
Leg:       BUY Put, strike 450, exp 2026-10-30
Conid:     920239556
Order Id:  141053591
Status:    Filled
Fill:      7.60
```

From the IBKR Orders & Trades tab (per Anand / Bhargav): expiry shown as **Oct 23 '26**.

### 3.2 What matches and what doesn't

| Attribute | SO alert | Payload → IBKR | IBKR Orders tab | Agreement |
|---|---|---|---|---|
| Symbol | SNPS | SNPS | SNPS | ✅ match |
| Right | Put | Put | Put | ✅ match |
| Strike | 450 | 450 | 450 | ✅ match |
| **Expiry** | **2026-10-30** | sent as **2026-10-30** | **Oct 23 '26** | ❌ mismatch |

This is **not** a symbol / strike / right mismatch. The entire discrepancy is isolated to **one field: expiry.**

### 3.3 Is it a different contract?

- On symbol, strike, and right — **no difference**; identical.
- On **expiry — unresolved and material.** Internal records (DB payload + test report) say **Oct-30**; the live IBKR Orders tab says **Oct-23**. Both cannot be true for the same fill.
- Because **expiry is part of option contract identity**, if the filled conid is genuinely Oct-23, then **yes — a different contract was traded** than the alert intended. This cannot be asserted as "same contract" until the conid's real expiry is read back (2.1).

### 3.4 Candidate root causes (priority order)

1. **Contract resolution picked the wrong expiry (highest impact).**
   The alert gives `strikeDesc "Oct-30 450 Puts P"` and `expiryDate 2026-10-30`; the integration resolves this to a conid via secdef search. If resolution matched symbol + strike + right but selected the **nearest weekly expiry (Oct-23)** rather than the exact Oct-30, it would silently trade the wrong contract. Options chains carry weeklies every Friday, so Oct-23 and Oct-30 are both valid Friday expiries — a "first match" / "closest expiry" bug would land on Oct-23. Fits Bhargav's instinct that the contracts differ.

2. **SO website vs API-alert mismatch (separate, upstream issue).**
   Bhargav's second point: the API alert may not match what the SO website shows for the same signal, implying a filtering-logic error **inside Sleek Options**. If the API payload itself carried a different expiry than the website displayed, the integration faithfully traded a bad input and the defect is upstream, before the integration. Needs the side-by-side in 2.2.

3. **Display / interpretation confusion (benign — must be verified, not assumed).**
   The IBKR tab could be showing a non-expiry date field or a formatting artefact. However, 21-Oct-2026 is a Wednesday, so "Oct 23" is not the trade date, making a simple trade-date misread unlikely. The "both are Fridays" observation is **neutral** — two different Fridays = two different weekly expiries = two different contracts; it argues *for* a real difference, not against it.

### 3.5 What is generating the confusion

Two things, to be kept separate:
1. The **test report labels the leg `exp 2026-10-30`** — echoing the alert's *intended* expiry rather than the **resolved contract's actual expiry (from the conid)**. So the report currently cannot be used to prove which contract was traded. This is the proximate source of the Anand-vs-IBKR-tab mismatch.
2. The **"both are Fridays"** reasoning is being read as implying equivalence, when it actually confirms the two dates could be **distinct weekly contracts**.

### 3.6 Direct answers to the questions asked

- **Is there a difference in contracts?** On symbol / strike / right — no. On **expiry — unresolved and material**; if the filled conid is genuinely Oct-23, then a different contract was traded (expiry defines option identity). Not confirmable as "same" until the conid expiry is read back.
- **If not, what caused the confusion?** (a) the report prints the alert's requested expiry instead of the resolved contract's actual expiry, so it can't verify the traded contract; and (b) the "both Fridays" reasoning is being used to imply sameness when it does the opposite.

---

## 4. Recommendations (regardless of outcome)

1. **Report should print the resolved contract's actual expiry** (from the conid), not the alert's requested expiry — so every future report is self-verifying.
2. **Contract resolution should assert an exact expiry match** against the payload `expiryDate` and fail / flag if that exact expiry is not found, rather than falling back to a nearby weekly.
3. **Keep the two concerns separate** in tracking: (i) IBKR contract-resolution expiry (Dias.Works side) and (ii) SO website ↔ API alert parity / filtering logic (Sleek Options side).

---

## 5. One-line summary for the thread

> Confirmed match on symbol/strike/right (SNPS 450 Put). Only divergence is expiry — our records show Oct-30, IBKR's tab shows Oct-23. Since expiry defines the option contract, we're treating this as a potential contract-resolution defect, not a display issue, until proven otherwise. Root-cause steps: (1) read back the true expiry of filled conid 920239556 from IBKR secdef; (2) compare SO website vs API alert expiry for this SNPS signal (upstream filtering check); (3) confirm the IBKR Orders-tab date field; then (4) a working session with Chandu / Vardhan to confirm the filtering / resolution logic. Will report findings.

---

*Dias.Works | RCA request prepared from `DevSrvr-alerts-21Oct2026.txt` and `IBKR-Daily-Test-Report-21Oct2026.html`. Paper-account activity only; no live trading.*
