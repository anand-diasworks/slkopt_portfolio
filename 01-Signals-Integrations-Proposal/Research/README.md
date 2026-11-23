# Signals Integration — Research & POC (Handover)

**Project:** Signals Integration (`#SignalsIntegration`) — Data Sync Layer + IBKR Integration (Phase 1)
**Owner (from handover):** Build/Design team
**Prepared by:** Dias Works research
**Last updated:** 15 September 2026

---

## What this folder is

This is the **research and proof-of-concept (POC)** work that de-risks the IBKR integration before the build. It contains: the IBKR API selection rationale, the alert→IBKR mapping analysis, live POC evidence, working probe scripts, and the open design/build questions.

**The team now owns this folder** and takes it forward into design and build. Treat it as reference and evidence — **not** production code.

> **Important:** the POC probe scripts are **throwaway curl probes** used to prove feasibility. They are **not** the production codebase. The DataMapper / alert→order transform is **deliberately not built** here — it is design-phase work. Build fresh (target stack .NET — version TBC, see questions), using this research as the reference and the evidence base.

---

## Start here (reading order)

1. **`POC/POC-Requirements-Context.md`** — why the POC exists, inputs, constraints.
2. **`POC/POC-Tech-Requirements.md`** — the technical shape of the probes.
3. **`POC/POC-Questions.md`** — ⭐ the open design/build questions (the handover backlog — start work from here).
4. **`Alert-to-IBKR-Mapping-Analysis.md`** — ⭐ the core design input: how alerts map to IBKR orders, gaps, and confidence.
5. **`IBKR-API-Selection-Research.md`** / **`IBKR-Trigger-Research.md`** — API choice + feasibility.
6. **`IBKR-Raw-Research-Order-Request.md`** — detailed order-flow findings (note: historical account references, see below).
7. **`POC/POC-Demo-Runbook.md`** — how to run the probes live; the current demo story.

---

## Current vs historical (read before running anything)

The POC ran across **three accounts over time**. Only the latest is current:

| Date | Account | Type | Status |
|------|---------|------|--------|
| 31 Aug | `DUR996658` | Trial paper, INR-funded, USD blocked | **Historical** |
| 11 Sep | `DUR996658` | (same trial) | **Historical** |
| **15 Sep** | **`DUT132444`** | **DEMO, USD-funded (USD 1,000,000), STK+OPT** | **CURRENT** |

- **Current account = `DUT132444`** (USD demo). This is the representative account.
- Older docs and the dated playbooks reference the trial account (`DUR996658`) and an INR fallback — keep them as a **timeline of evidence**, but build against the current account.
- Some probe scripts (`probe-order.ps1`, `probe-order-inr.ps1`) have **old account ids / instruments hardcoded** — they are legacy. Use **`probe-order-usd.ps1`** (auto-detects the account) for current work.

### POC evidence timeline (playbooks in `POC/demo/`)
- `POC_playbook_31082026.txt` — mechanics + USD rejection + FX block (trial).
- `POC_play book_11092026.txt` — session, market data, INR order accepted (trial).
- `POC_playbook_15092026.txt` — **USD order accepted on the demo account + idempotency (current).**
- `POC-Observations.txt` — running results log. `POC-API-Endpoints.txt` — endpoint quick reference.

---

## What was proven (POC status)

| Capability | Status |
|-----------|--------|
| Authenticated IBKR session (Client Portal Web API via Gateway) | ✅ Proven |
| USD-funded demo account (`DUT132444`, DEMO, USD 1,000,000) | ✅ Confirmed |
| Market data for alert instruments (SYF, HOOD, CCJ, ENPH) — delayed | ✅ Proven (11 Sep) |
| Contract resolution (multi-listing → correct US conid) | ✅ Proven |
| USD order **accepted** on US instrument (SYF/NYSE) | ✅ Proven (15 Sep) |
| Idempotency (duplicate client order id rejected) | ✅ Proven |
| Order **fill** execution | ⏳ Pending US market open (async; retrieve via `probe-order-status.ps1`) |
| Partial success / partial failure (Scenarios 3 & 4) | ❌ Design/validation item |

---

## Folder map

| Path | What it is |
|------|-----------|
| `POC/` | Requirements, tech spec, questions, demo runbook, and `demo/` playbooks + evidence notes |
| `probe-scripts/` | curl/PowerShell probe scripts + captured `*-output.txt` evidence (and `0831/` backup) |
| `data/` | Sample alert JSON (`Alert.JSon`) — the input the mapping analysis is based on |
| `learning/` | Reference/learning material (e.g. US trading alerts guide) |
| `postman/` | Postman collection for the IBKR probes |
| `Alert-to-IBKR-*` | Mapping analysis, developer review, summary (design input) |
| `IBKR-*` | API selection, trigger/feasibility, raw order-request findings |
| `SleekOptions-IBKR Understanding.xlsx` | Working understanding spreadsheet |

> **Note:** the IBKR Client Portal **Gateway** binary is **not** in this folder (moved out). Download it separately; run with `bin\run.bat root\conf.yaml` (JDK 21 on `JAVA_HOME`). Setup + run steps are in `POC/POC-Demo-Runbook.md`.

---

## Credentials & security

- **No credentials are stored in this folder.** IBKR account credentials are held separately (request from the project owner / secure vault).
- The current account (`DUT132444`) is a **paper/DEMO account (no real money)** — but treat any credentials as sensitive regardless.
- **Never commit credentials to version control** or include them in client-facing material. If credentials ever land in git history, **rotate them.**

---

## How to run the probes (quick)

From `probe-scripts/` in **PowerShell** (not cmd):
```powershell
# once per new window:
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process

# 1) start the Gateway (from wherever it now lives) and log in at https://localhost:5000
# 2) confirm session:
.\probe-curl.ps1
# 3) read-only checks:
.\probe-ledger.ps1
.\probe-snapshot.ps1
# 4) USD order (demo account):
.\probe-order-usd.ps1 -Symbol SYF
# 5) after US market open, capture the fill:
.\probe-order-status.ps1
```
Full presenter/runbook detail: `POC/POC-Demo-Runbook.md`.

> Gateway sessions time out — if calls return `authenticated:false` / "no bridge" / `HTTP 000`, re-login at `https://localhost:5000` and re-run.

---

## The handover backlog (what to drive next)

From `POC/POC-Questions.md`:
- **Mapping (A1–A14):** quantity/side/order-type policy, option-right conflict, `strikeDesc` parsing, straddle fan-out, staged exits, position/parent correlation, **ingest schema (A13 — biggest lever)**, idempotency (A10 — confirmed).
- **Client-facing (B1–B7):** **client .NET version (B1/B2)**, USD account (B3 — satisfied), sample-alert validity, market-data entitlements, hosting/auth model.
- **Fill lifecycle & timing (C6.1–C6.5):** sync-accept vs async-fill, polling vs WebSocket, extended-hours (`outsideRTH`), test strategy with mocked responses, **US market hours + DST handling (C6.5)**.

These are the items to resolve through Discovery before/while building.

---

*Handover package prepared by Dias Works. "Dias Works" and "DWI Agency" are trading names referring to the legal entity Dotweb Ideas LLP.*
