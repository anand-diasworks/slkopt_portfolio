# Issue, Root Cause & Impact Analysis — Missing STX Entry in Dev Logs / IBKR Portal

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Prepared by:** Dias.Works
**Date of observation:** 26 October 2026
**Severity:** Low (test-environment visibility issue — **no functional defect** in the integration)
**Status:** Root cause identified; a process recommendation is proposed for sign-off.

> **Source:** `Observation-26Oct2026.txt`, `DevSrvr-alerts-26Oct2026.txt`, Sleek Options portal screenshot `SleekOptionsPortal-26Oct2026.png`.
> **Environment note:** The **Dev** DB points to the **Prod** DB **read-only**. The IBKR Integration code runs **only on Dev** (against a **paper trading** account); **Prod has no integration code**. Both the Dev webhook reader and the Prod webhook reader read from the same (prod) alert source.

---

## 1. Issue

On 26-Oct, symbol **STX** showed an **Entry** (and subsequently **Exit 1 + Exit 2**) on the **Sleek Options portal**, but the same STX trade **did not appear** in either:

- the **Dev instance** paper-trading logs (`DevSrvr-alerts-26Oct2026.txt`), or
- the **IBKR Portal** Orders / Trades (paper account `DUR292360`).

**Verification:** A search of the 26-Oct Dev alert log returns **no STX entry** — confirmed. The portal screenshot confirms STX was traded on the Sleek Options side.

---

## 2. Root Cause

The STX alert was **picked up by the Prod webhook reader instead of the Dev webhook reader.**

- The integration code (which places paper-trading orders to IBKR) runs **only on Dev**. Prod has **no** integration code.
- Normally the **Dev** webhook reader is the one actively consuming alerts, so trades flow Dev → IBKR paper account → Dev logs.
- On 26-Oct, log investigation showed the **Prod** webhook reader consumed the STX alert. Because Prod has no integration code, **no IBKR paper order was placed and nothing was written to the Dev logs or the IBKR Portal** for STX.

In short: **two readers consume the same alert source, and on this occasion the Prod reader won the STX alert**, so STX never reached the Dev-only integration path.

This is a **test-environment / alert-consumption visibility issue**, not a bug in the alert→IBKR mapping or order placement. The STX trade itself is correctly reflected on the Sleek Options portal (Entry + Exit 1 + Exit 2).

---

## 3. Evidence

| Source | What it shows |
|--------|----------------|
| Sleek Options portal (`SleekOptionsPortal-26Oct2026.png`) | STX **Entry + Exit 1 + Exit 2** recorded |
| Dev alert log (`DevSrvr-alerts-26Oct2026.txt`) | **No STX** entry (confirmed — zero matches) |
| IBKR Portal (paper `DUR292360`) | **No STX** order/trade |
| Prod logs | STX alert **consumed by the Prod webhook reader** (the fact that resolved the search) |

For completeness, the 26-Oct Dev log did process other symbols normally (e.g. TMUS SELL Filled, AKAM/AMAT/CSCO/EWZ/MDB BUY Filled, SMMT SELL, plus expected `NOT_EXECUTED` on ZS and an options-permission `Rejected` on KRE), so the Dev path was otherwise healthy that day.

---

## 4. Impact

- **Functional impact:** None. The integration behaved correctly for every alert it actually received; STX simply never reached it.
- **Operational / time impact:** **~20–30 minutes** lost per occurrence to reconcile the discrepancy by cross-checking Dev logs, Dev DB, IBKR Portal, and finally Prod logs.
- **Risk if unaddressed:** Repeated investigation overhead and ambiguity during testing; harder to trust "missing" trades as genuine defects vs. reader-contention artifacts. No financial risk (paper account; no real money).

---

## 5. Recommendation

**Move the integration to run against PROD, retaining the Paper Trading account (no real money).**

- Keeps execution on the **paper account** (`DUR292360`) — no real-money exposure.
- Removes the Dev-vs-Prod reader contention that hides trades and costs reconciliation time.
- Puts logs and alert consumption in one place, so a "missing" trade is unambiguous.

**Concurrence:** Chandu was notified and, together with Vardhan (logs investigation), proposed proceeding to **PROD with the Paper Trading account**.

---

## 6. Next Steps

1. Dias.Works to send a formal notification to stakeholders requesting a **proposal for PROD deployment support** (as discussed with Chandu on 26-Oct).
2. Request **Dinesh's access** to the Prod environment and **logs access** (if there is a permitted and secure way) to run and observe the integration.
3. Confirm the paper-trading account remains the execution target on Prod.
4. Clarify webhook-reader ownership on Prod to avoid duplicate consumption.

---

*Prepared by Dias.Works. Grounded in the 26-Oct observation note, the Dev alert log, and the Sleek Options portal screenshot. The STX absence in the Dev log is verified.*
