# POC — SELL Order (Exit / Close) Requirements

**Project:** Signals Integration (`#SignalsIntegration`)
**Purpose:** Mimic the **SELL / exit** side of trading against existing POC positions, to complement the proven BUY/entry path. Input to design.
**Account:** `DUT132444` (DEMO, USD) — no real money.
**Date:** 15 September 2026
**Status:** Draft (throwaway probe — mechanics only, not production code)

---

## 1. Why do this

- We proved **BUY / entry** end-to-end (SYF, HOOD — submit → accept → fill → position).
- A **SELL / close** exercises the other order side and maps to the alert model: `entryAlert` → BUY-to-open, `exitAlert` → SELL-to-close.
- We currently hold **1 SYF + 1 HOOD** (from the BUY fills) — ideal, ready-made positions to close.
- Proving SELL closes the basic **round-trip** (open → close) and produces **realized P&L** evidence — a strong design input.

---

## 2. Scope

**In scope (POC):**
- Place a **SELL 1** market order for **SYF** and for **HOOD** (close the exact quantity held).
- Observe: submission acceptance, fill (in-hours), position going to **0**, and **realized P&L**.
- Reuse the proven flow: resolve conid → submit → poll status → check position.

**Out of scope (design-phase, not built here):**
- Staged / partial exits (`exit1/2/3`) — see mapping analysis §5, questions A8.
- Position/quantity tracking logic (how much remains) — questions A8/A9/C.
- Options SELL, straddle-leg close, short-selling (SELL with no position).
- Alert→order mapping (still design-phase).

---

## 3. Preconditions

- Session authenticated (`probe-curl.ps1` → `authenticated:true`).
- US market **open** (for an immediate fill; otherwise it rests until open, same as BUY).
- Positions exist to sell: confirm via `probe-order-status.ps1` — expect **SYF 1, HOOD 1**.
- Sell **only the quantity held (1 each)** to avoid an unintended short position (see §6).

---

## 4. The request (what changes vs BUY)

Same order endpoint and body shape as the USD BUY probe; the **only functional change is `side: "SELL"`**.

```
POST /iserver/account/{acct}/orders
{
  "orders": [
    { "conid": <SYF/HOOD conid>, "orderType": "MKT", "side": "SELL",
      "quantity": 1, "tif": "DAY", "cOID": "<unique>" }
  ]
}
```
- `conid`: SYF 162231797 / HOOD 504546674 (resolve fresh to be safe).
- `quantity: 1` — matches the held position (a full close).
- unique `cOID` per run (idempotency — already handled by the script pattern).

---

## 5. Expected result / what to capture

- Submit → `order_id` + `Submitted` (open) or `PreSubmitted` (closed).
- Poll status → `Filled`, `sizeAndFills "1"`, `orderDesc "Sold 1 SYF ..."`, an `avgPrice`.
- `positions/0` → the symbol's position drops to **0** (or the row disappears).
- **`realizedPnl`** becomes non-zero (buy price vs sell price) — the round-trip P&L. This is new evidence vs BUY.

Capture the raw responses to `order-sell-output.txt`, same as the other probes.

---

## 6. Safety / cautions

- **Sell only what is held (1).** Selling more than the position opens a **short** — on a demo it's harmless but it muddies the "clean close" evidence. Keep it to the held quantity.
- Paper/DEMO account only; one order per symbol per run; no rapid-fire.
- **Shared account (`DUT132444`)** — SELLs are visible to the client too; coordinate so a close isn't mistaken for client activity.
- Confirm the position exists **before** selling (don't SELL a symbol you don't hold, unless deliberately testing short behaviour — which is out of scope here).

---

## 7. If mimic-tested, what it proves for design

- **Order side = SELL** works via the same endpoint/flow as BUY (symmetry confirmed).
- **Round-trip** (open → close) and **realized P&L** shape — fields the Response Processing / persistence layer must store.
- Reinforces the alert-side mapping: `exitAlert` → SELL-to-close is mechanically viable.
- Leaves the *hard* exit problems explicitly to design: **staged exits, remaining-quantity tracking, position/parent correlation** (A8/A9) — the POC proves the mechanic, not the state logic.

---

## 8. Open questions / pointers (for design + SME)

1. **Close semantics:** is an exit always a full close of the position, or partial (staged `exit1/2/3`)? How is the **remaining quantity** known? (A8)
2. **Position source of truth:** does the integration track its own positions, or query IBKR positions before each SELL? (A9 / C — reconciliation)
3. **Sell quantity origin:** the exit alert doesn't carry quantity — where does the SELL size come from? (mirrors the BUY sizing gap, A1)
4. **Short-selling:** should a SELL ever exceed/precede a holding (open a short), or is SELL strictly close-only in Phase 1?
5. **Order type for exits:** market vs limit on close; is `exit.price` an execution limit or reference? (A3)
6. **Matching exit→entry:** how is a SELL correlated to the original BUY/position (via `parent_id`/`alert_id`)? (A9)
7. **Realized P&L capture:** which fields (realizedPnl, fill price, commission) must persist for reporting?
8. **Poll-to-terminal:** same as BUY — poll until Filled/Cancelled/Rejected with a timeout, not fixed retries. (C6.2)

---

*Throwaway POC requirement. Mechanics only; mapping and state logic remain design-phase.*
