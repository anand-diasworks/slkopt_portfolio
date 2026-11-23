# RCA — Conclusion Report: SNPS Expiry / Contract Discrepancy (21 Oct 2026)

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Date:** 21 October 2026
**Prepared by:** Dias.Works
**Status:** **Root cause confirmed · Fix applied · Retest pending**
**Environment:** IBKR **paper** account `DUR292360` (user `bxbctv878`), gateway `https://localhost:5000/v1/api`

**References:**
- `RCA-Request-SNPS-Expiry-Contract-21Oct2026.md` — investigation request
- `DevSrvr-alerts-21Oct2026.txt` — webhook alert DB entries + prepared payload + chat
- `IBKR-Daily-Test-Report-21Oct2026.html` — test report (alert → IBKR execution)
- Developer RCA (Dinesh) — root cause and fix

---

## 1. Conclusion (Headline)

**The root cause is on the Dias.Works integration side — specifically the IBKR option-contract lookup (`ResolveConidAsync`), not the Sleek Options alert system.**

The contract lookup matched the option by **month only** and selected the **first weekly expiry returned (Oct 23)** instead of the alert's **exact expiry (Oct 30)**. The order placed and filled correctly in every other respect — it was simply booked on the **wrong-dated contract**.

- The **Sleek Options alert and the SO website were both correct** (Oct 30). There was **no web-vs-API mismatch** and **no upstream filtering error**.
- The discrepancy the client saw on the IBKR Trades screen (Oct 23 '26) was introduced entirely by our contract-selection logic.
- **Fix applied:** `ResolveConidAsync` now matches the **exact expiry date** before placing; if no exact-date contract exists, it **does not place** (logs the available expiries) rather than trade the wrong date.

> Validation note: this conclusion matches the decisive hypothesis from the RCA request (contract resolution selecting a nearby weekly via month-only matching). The developer RCA confirms conid `920239556` was the **Oct 23** contract, resolving the open "true expiry of the conid" question.

---

## 2. Root Cause (Confirmed)

**Where:** IBKR option-contract lookup — `ResolveConidAsync`.

**What went wrong:**
1. The alert carried the exact expiry `2026-10-30`.
2. The code converted that to a **month code** `OCT26` and asked IBKR for matching contracts.
3. A month code returns **every expiry in that month** for the strike — Oct 2, Oct 9, Oct 16, Oct 23 (weeklies) and Oct 30 (monthly), all Fridays.
4. The code picked the **first in the list (`infoArr[0]`)** = **Oct 23** — not the alert's Oct 30.
5. A valid option order was placed, but on the **wrong expiry**.

**Why it looked like a web-vs-API mismatch (but wasn't):** both the SO website and the API alert correctly said Oct 30. The wrong date was introduced solely by our contract selection discarding the exact day and keeping only the month.

**Why "both Fridays":** Oct 23 and Oct 30 2026 are both Fridays (weekly + monthly expiries). Month-only matching returned all Fridays in the month and took the first — which is why the earlier "both are Fridays" observation was a symptom, not a reassurance.

---

## 3. Order Logic — Step by Step (SNPS example)

| Step | Detail | Outcome |
|---|---|---|
| 1. Alert arrives | SNPS, Puts, strike 450, expiryDate 2026-10-30, riskLevel Primary | — |
| 2. Filter check | Single-leg Put, Primary risk → allowed (not a straddle, not filtered) | ✅ Correct |
| 3. Build leg | `{ symbol: SNPS, right: P, side: BUY, strike: 450, expiry: 20261030, qty: 3 }` | ✅ Correct |
| 4. Resolve contract | Convert `20261030` → month code `OCT26` → IBKR returns all Oct-2026 450 Puts → **took the first = Oct 23** | ❌ **Bug** (should be Oct 30) |
| 5. Place order | BUY 3 on the Oct 23 contract → IBKR reply prompt → **Filled @ 7.60**, order id `141053591`, conid `920239556` | ⚠️ Filled, wrong expiry |

**Result:** the order placed and filled — the only defect was the **expiry of the chosen contract**, caused by month-only matching.

---

## 4. The Fix (Applied)

`ResolveConidAsync` now matches the **exact expiry** (`maturityDate == 20261030`) before placing, instead of taking the first month contract:

- **Exact-date contract exists (normal case)** → places on the correct expiry (Oct 30). ✅
- **No exact-date contract** → **does not place**; logs the available expiries rather than trading a wrong date. ✅ (fail-safe)

After the fix, the IBKR Trades contract date will match the alert's expiry and the SO website.

---

## 5. Validation of the RCA

| Check from the RCA request | Finding |
|---|---|
| 2.1 True expiry of filled conid `920239556` | Confirmed = **Oct 23** → wrong-expiry contract traded. Decisive question answered. |
| 2.2 SO website vs API alert expiry | Both correctly = **Oct 30**. No upstream/filtering error. Bhargav's web-vs-API suspicion does not hold. |
| 2.3 IBKR Orders & Trades tab date | The "Oct 23 '26" shown was the **actual expiry of the traded contract** — a correct display of a wrongly-selected contract, not a display artefact. |
| 2.4 Filtering / resolution logic correct? | Filtering was correct (SNPS Primary Put allowed). **Resolution** was the defect (month-only match). |

The RCA is **consistent with all evidence** in the alert log and test report. Conclusion accepted.

---

## 6. Actions Required

| # | Action | Owner | Priority | Status / Due |
|---|--------|-------|----------|--------------|
| 1 | **Retest the fix** — place a fresh single-leg order from a live alert during market hours and confirm the IBKR Trades expiry **matches the alert's exact expiry** (paper account). | Dias.Works (Dinesh) | High | Next market-hours window |
| 2 | **Verify the no-exact-match path** — confirm that when no contract exists for the exact expiry, the order is **not placed** and the available expiries are logged. | Dias.Works (Dinesh) | High | With retest |
| 3 | **Handle today's erroneous position** — the 21-Oct SNPS **Oct 23 450 Put (BUY 3 @ 7.60)** was booked on the wrong-dated contract (paper account). Confirm it needs no action beyond noting it was a paper test, or close/flag it as agreed. | Dias.Works + Sleek Options (Bhargav) | Medium | Confirm at review |
| 4 | **Update the test report template** to print the **resolved contract's actual expiry (from the conid)** alongside the alert's requested expiry, so future reports are self-verifying. | Dias.Works (Dinesh) | Medium | Before next daily report |
| 5 | **Regression check across option types** — confirm exact-expiry matching also holds for Calls and for monthly-vs-weekly edge cases (e.g. symbols with only monthly expiries). | Dias.Works (Dinesh) | Medium | With retest |
| 6 | **Communicate the conclusion to the client** — share this report / one-line summary with Bhargav & Chandu, confirming the alert and SO website were correct and the defect was ours and is fixed. | Dias.Works (Anand) | High | On sign-off of this report |
| 7 | **Confirm no further action needed on SO side** — since website and API both matched, formally close Bhargav's "filtering logic error between web app and API" concern. | Sleek Options (Bhargav / Vardhan) | Low | At review |

---

## 7. One-Line Summary for the Client

> Root cause is on our side: the IBKR contract lookup matched by month only and picked the first weekly (Oct 23) instead of the alert's exact expiry (Oct 30). The alert itself was correct and matched the SO website — there was no web-vs-API mismatch. Fixed — we now resolve the exact expiry date before placing, and will not place if the exact-dated contract is unavailable. Today's order did fill; it was just on the wrong-dated contract due to this selection logic. Retest to confirm on the next market-hours window.

---

*Dias.Works | RCA conclusion prepared from the developer RCA (Dinesh), `DevSrvr-alerts-21Oct2026.txt`, and `IBKR-Daily-Test-Report-21Oct2026.html`. Paper-account activity only; no live trading.*
