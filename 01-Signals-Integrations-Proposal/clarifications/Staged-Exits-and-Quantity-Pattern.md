# Signals Integration (Phase 1) — Clarification: Staged Exits & the "3/1/1/1" Quantity Pattern

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Prepared by:** Dias.Works
**Purpose:** Explain, from the project's own records, how **Exit 1 / Exit 2 / Exit 3** work and what the **"3/1/1/1"** quantity pattern means.
**Status:** Answered (interim rule agreed) — a few related items remain open (see §5).
**As of:** 23 October 2026

> **Source note:** Grounded in `Consolidated-Responses.md` (SLK-2), `Tracker-Cell-Ready-Responses.md` (Row 2), `Alert-IBKR-Test-Report.html` (§3, §4.1), and the daily alert logs (`DevSrvr-alerts-21Oct2026.txt`). Open points are flagged rather than assumed.

---

## 1. The requirement in one line

A position opened by an **entry** alert is **closed in up to three staged steps** — Exit 1, Exit 2, Exit 3 — and the quantity rule that pairs with those steps is **"3 in, 1 + 1 + 1 out"**, written **3/1/1/1**.

---

## 2. How Exit 1, Exit 2, Exit 3 work

Exits are **staged**: the position is not closed in a single order. The alert payload expresses this with structured fields.

### 2.1 What each exit stage carries

Each staged exit is its own object on the alert, carrying three values:

| Stage | Fields | Typical trigger / reason (from logs) |
|-------|--------|---------------------------------------|
| `exit1` | `price`, `date`, `reason` | Profit-taking, e.g. **">= 50% from alert price"** |
| `exit2` | `price`, `date`, `reason` | Next staged take-profit |
| `exit3` | `price`, `date`, `reason` | Emergency / stop, e.g. **"Emergency Exit (-60% from entry)"** |

Two additional boolean flags track progress through the sequence:

- **`exit1Triggered`** — Exit 1 has already fired.
- **`exit2Triggered`** — Exit 2 has already fired.

These flags tell the system **where in the sequence** an incoming exit alert sits. *(`Alert-IBKR-Test-Report.html` §4.1 — "Indicates prior exit stages already fired")*

### 2.2 Order-side behaviour

- Every exit alert maps to a **SELL** (entry = BUY, exit = SELL).
- **For exits only**, the handler first reads P&L via `GET iserver/account/pnl/partitioned` **before** placing the SELL — because a SELL closes an existing position, whereas a BUY entry has no position yet. *(`Alert-IBKR-Test-Report.html` §3)*
- Worked example from the live traces: the **ENPH "Exit-3 Emergency Put"** run shows `exit1Triggered & exit2Triggered = true` (i.e. this is the third and final stage), reads P&L (a position was present), then SELLs. *(`Alert-IBKR-Test-Report.html` §6)*

### 2.3 Lifecycle

```
entryAlert  ──► open position (BUY 3)
   │
   ├─ exit1  ──► SELL 1   (e.g. ">= 50% from alert price")
   ├─ exit2  ──► SELL 1   (next staged take-profit)
   └─ exit3  ──► SELL 1   (e.g. "Emergency Exit (-60% from entry)")
                 position fully closed
```

---

## 3. What "3/1/1/1" means

This is the **quantity rule** that pairs with the three exit stages. It is **answered** in the clarifications.

- **Enter 3** contracts on the entry alert.
- **Close 1** at each staged exit: 1 at Exit 1, 1 at Exit 2, 1 at Exit 3.
- 1 + 1 + 1 sums back to the 3 opened → the position is fully unwound by Exit 3.

> Bhargav (verbatim intent): *"use quantity as three, not multiple of three… you always get buy 3, three quantity for each alert."* The three staged exits sum back to the 3 opened. *(`Consolidated-Responses.md` SLK-2)*

**Important correction captured in the record:** quantity is **3 per alert**, **NOT** a multiple of any alert value (an earlier shorthand of "multiples of 3" was corrected during the call). For the first cut, the quantity sent to IBKR is **always 3**. *(`Consolidated-Responses.md` SLK-2; `Tracker-Cell-Ready-Responses.md` Row 2)*

---

## 4. Variations

- The pattern can vary with size — e.g. a size of **4** could be **2/1/1** — with trade-offs. *(`Consolidated-Responses.md` SLK-2)*
- **For simplicity, the agreed first-cut is 3 in, 1 + 1 + 1 out.**
- Scaling to multiples of three (6, 12, …) is a **future UI-driven feature**, where the user selects the multiple.

---

## 5. Open / to confirm

| # | Item | Owner | Reference |
|---|------|-------|-----------|
| 1 | Production **quantity source** — the real Sleek Options Web API/alert is expected to carry quantity (not visible in current samples); confirm against the Web API documentation | Vardhan / Chandu → Dias Works | SLK-2 |
| 2 | Per-stage **order type** — entry = marketable-limit (day); exit-1/exit-2 = limit sell; exit-3 = aggressive marketable-limit **vs** Shimming's **Relative (REL)** proposal (better fills on wide option spreads). Dias Works to analyze and recommend | Dias Works (analysis) + Shimming + Chandu | SLK-3 / IBKR-3 |
| 3 | **TIF** — agreed **GTC for all orders** (default GTC if absent); noted here for completeness as it interacts with staged fills | Sleek Options (Bhargav) / Dias Works | Row 6 |

---

## 6. Summary

- **Exit 1 / 2 / 3** are staged partial exits, each with its own `price` / `date` / `reason`, with `exit1Triggered` / `exit2Triggered` marking sequence progress; each maps to a SELL (with a P&L read first).
- **"3/1/1/1"** = enter 3, then close 1 at each of the three exits — fully closing the position by Exit 3.
- Interim rule: **quantity always = 3**; multiples are a future UI feature. Production quantity source and per-stage order type remain open.

---

*Prepared by Dias.Works. Grounded in existing clarification records; open points flagged for client confirmation.*
