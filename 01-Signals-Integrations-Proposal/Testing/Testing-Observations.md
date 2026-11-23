# Testing Observations — Signals Integration (IBKR)

**Project:** Signals Integration (Phase 1) — IBKR Integration
**Client:** SleekOptions Investment LLC
**Maintained by:** Dias.Works
**Purpose:** Running log of testing observations from live paper-trading runs: what was seen, how it was checked, and the outcome. Confirmed code or logic defects are promoted to the RCA / Defect Log (`defects/RCA-Log-IBKR-Integration.md`). This log keeps the observation, the evidence, and non-defect findings.
**Last updated:** 06 November 2026

> All activity is on the IBKR paper account (virtual money). No live trading, no real-money impact.

---

## How to use this log (going forward)

- **One row per observation.** Add the next row as OBS-009, OBS-010 and so on. Do not renumber existing rows; other documents cite these IDs.
- **Keep sub-findings in the same row.** Failure explanations, round-trip checks, not-executed and skipped counts, and follow-on findings go in the parent row. Use line breaks inside the cell.
- **Use the Reference column** to point to the section or item where each finding is explained in full (report section, MoM section, RCA row).
- **Promote defects.** If an observation is a confirmed code or logic defect, log it in the RCA / Defect Log and put the RCA ID in the Linked item column.

**Outcome values:** Defect (→ RCA ID), Non-defect (correct by design / display / infrastructure / account), Folded (merged into another item).
**Status values:** Open, Parked, Low priority, Closed.

---

## Observation Log

| ID | Date | Observation | Reconciliation / evidence | Root cause / conclusion | Outcome | Status | Linked item | Reference (where explained) |
|----|------|-------------|---------------------------|-------------------------|---------|--------|-------------|-----------------------------|
| OBS-001 | Reported 22-Oct-2026<br>Seen in logs 23-Oct-2026 | DELL position appeared as an entry (BUY) in the IBKR logs, but no matching entry alert existed in the MTJS alert table. The action came through as a buy where a sell/exit was expected. Raw DB payload showed `alert type = entry`. | TradersPost webhook logs showed the same alert was a SELL (exit).<br>SleekOptions UI: DELL's last genuine entry was 15-Oct; nothing on the 21st or 23rd. | Entry/exit determination read the exit as an entry. There was no Exit→Entry correspondence check and no account match on exit.<br>Fix: an exit must map to an existing entry (alert ID / parent ID) in the same account. Applied; retested 27-Oct.<br>To verify against IBKR docs: call entry = buy, put entry = sell. | Defect → RCA-003 | Closed. Confirmed effective in the 03–05 Nov window | RCA-003<br>OBS-005 | 26-Oct MoM §1, §4, §6, §7; Actions #1, #2, #4<br>RCA log, row 3 |
| OBS-002 | 26-Oct-2026 | An alert not shown on the SleekOptions UI can still be sent to the webhook and acted upon. | UI filtering (stored procedure behind the `option alerts` endpoint) differs from the DB/webhook trigger payload filtering.<br>Starting point: website → network call → endpoint → stored procedure. | Cause not yet established.<br>Agreed baseline: anything acted upon by the system must be visible on the SleekOptions UI. | Not yet an RCA row. Higher priority than OBS-004 | Open. Under investigation | MoM Action #3<br>Follow-up I6 | 26-Oct MoM §5, Action #3 |
| OBS-003 | 26-Oct-2026 | IBKR showed 3 rows of qty 1 at the same price (DELL about 1940; TMUS 2.75 × 3 = 8.25), with small fee differences (0.77 / 0.36 / 0.44). | Appears to be IBKR splitting the fills of one qty-3 order, not three separate orders. | Likely display only; Dinesh to confirm.<br>Note: qty 1 is not a valid entry. Entries are multiples of three (3/1/1/1 rule), which is a quick way to tell an exit row from an entry. | Non-defect (likely display) | Parked. To confirm | MoM Action #5 | 26-Oct MoM §3, Action #5 |
| OBS-004 | 26-Oct-2026 | A DELL alert created on 21-Oct triggered on 23-Oct and is not visible on the SleekOptions UI. | Alert was queued on the 21st. Database or reader was likely down, so it was processed late. Webhook triggers fire on insert and do not fire for rows inserted before the current day. | Likely infrastructure. Vardhan to verify a DB shutdown on that day. | Non-defect (infrastructure) | Low priority. Open to verify | MoM Action #6<br>RCA-002 | 26-Oct MoM §5, Action #6 |
| OBS-005 | 26-Oct-2026 | Processing an exit (sell) must also match the account of the corresponding entry. A sell cannot execute without a corresponding buy or held position in the same account. | Requirement raised in the 26-Oct walkthrough. | Added as a verification step in the RCA-003 fix. | Folded into OBS-001 | Closed with RCA-003 | RCA-003<br>MoM Action #4 | 26-Oct MoM §6, Action #4 |
| OBS-006 | 02-Nov-2026 | No alerts received on 02-Nov, the first day after the Production move was approved (28-Oct). | Monitoring confirmed the pipeline was not yet live in Production. Code was still only on Dev. Dias.Works had made no Production deployment that day. | Expected state. Production deployment was scheduled for 03-Nov. SleekOptions was notified. | Non-defect (expected state) | Closed | None | OBS-007 (deployment) |
| OBS-007 | 03-Nov-2026 to 05-Nov-2026 | **Production deployment (03-Nov):** Integration Layer code on Azure Production, pointed to the named URL. IBKR Gateway runs on the Dev instance (Docker).<br>**Window result:** 386 alerts, 159 orders placed, 3 failed, 4 not executed, 220 skipped.<br>**Multi-day round trips:** entries and staged exits (exit 1 / 2 / 3) across days matched their entries.<br>**Failures (3):** IT Put 190 rejected ×2 on 03-Nov. MRK Put 143 rejected on 04-Nov.<br>**Not executed (4):** ZS and MS, exact contract unavailable.<br>**Skipped (220):** straddles (deferred) and exits with no prior entry in this session.<br>**05-Nov fills:** most orders stayed PreSubmitted / PendingSubmit. See OBS-008. | Counts reconcile against the webhook log and the orders table (per-day figures in the table below).<br>Gateway returned HTTP 200 for the 05-Nov orders, and they were written to `ibkr_orders`. | **IT ×2:** account `DUR292360` lacks the options strategy permission tier (account configuration).<br>**MRK:** the exit SELL arrived while the entry BUY was still PreSubmitted, and IBKR blocks open orders on both sides of one contract. Fix: hold the exit until the entry is confirmed.<br>**Not executed:** correct under the no-substitution rule; logged, no order, no fallback.<br>**Round trips:** confirm the RCA-003 fix. | Non-defect. MRK is a code improvement for the next iteration | Closed | OBS-Nov-1 (IT)<br>OBS-Nov-2 (MRK)<br>RCA-003<br>OBS-008 | Test-Summary-03to05Nov2026.html: §1 overview, §2 round trips, §4 failures, §5 not executed, §6 skipped<br>RCA log rows 4 and 5<br>IBKR-Daily-Test-Report-03to05Nov2026.html |
| OBS-008 | 06-Nov-2026 (Friday) | After the market opened on 06-Nov, most of the orders left PreSubmitted / PendingSubmit on 05-Nov (account `DUR292360`) were observed Filled at IBKR. "Most", not "all": any still unfilled are not itemised.<br>**Orders report (3–6 Nov):** 118 alert_id groups, 210 order legs (100 BUY, 110 SELL), 207 accepted, 3 rejected, 6 not executed.<br>**Rejects:** unchanged at 3 (IT ×2, MRK). None on 05 or 06 Nov.<br>**Not executed rose from 4 to 6:** MCD 270 Put (exp 27-Nov) and MS 192.5 Call (exp 20-Nov), both on 06-Nov.<br>**MS 192.5 Call (20-Nov)** was unavailable on 04, 05 and 06 Nov. ZS differs each time (260 on 03-Nov, 207.5 on 05-Nov).<br>**Report wording:** the footer says 3 rows were excluded from the table, but the table includes the 3 rejects (210 = 207 + 3). | Report summary cards match the table rows exactly.<br>**Evidence limit:** the report counts PreSubmitted, Submitted and PendingSubmit as Filled, so it cannot show which 05-Nov orders moved to Filled on 06-Nov. That rests on the IBKR account observation. For per-order proof, export `order_status` from `ibkr_orders` or the IBKR Trades report for 05–06 Nov.<br>**Count check:** the 03–05 Nov summary says 159 placed, while `ibkr_orders` ids 102–259 span 158 rows. Ids may have gaps, so this may be benign. | No 05-Nov order was lost or mis-routed. Orders were held at IBKR and executed after the open. This fits IBKR paper-simulation behaviour. The specific trigger (market-data entitlement, a competing login, or something else) is not confirmed.<br>Both new not-executed cases follow the no-substitution rule. | Non-defect | Closed. Trigger not independently confirmed | OBS-Nov-3<br>Follow-up N6 (closed), N10, N11 | IBKR-Orders-By-AlertId-3to6Nov2026.html: Summary, Failed, Not executed sections<br>OBS-007 |

---

## Supporting data — 03–05 Nov window (OBS-007)

| Date | Alerts | Success | Failed | Not exec | Skipped |
|------|--------|---------|--------|----------|---------|
| 03 Nov | 146 | 52 | 2 | 1 | 91 |
| 04 Nov | 149 | 58 | 1 | 1 | 89 |
| 05 Nov | 91 | 49 | 0 | 2 | 40 |
| **Total** | **386** | **159** | **3** | **4** | **220** |

---

## Cross-references

- **RCA / Defect Log:** `defects/RCA-Log-IBKR-Integration.md` (RCA-001 expiry match; RCA-002 infrastructure; RCA-003 exit→entry; OBS-Nov-1 to OBS-Nov-3).
- **Follow-up items:** `../clarifications/Follow-up-Items-Open-Actions-and-Questions.md` (I6, N6, N10, N11).
- **Minutes:** `../Meetings/Minutes of Meeting-26-Oct-2026.md`.
- **Daily reports and alert logs:** `daily-test-report/`, `DevSrvr-alerts-*.txt`, converted with `Convert-AlertLog-ToCsv.ps1`.
- **Test plan:** `Test-Plan-Paper-Trading-Progression.md` (Cycle A/B, metrics, Production Go).

---

*Dias.Works | Testing Observations — Signals Integration (IBKR). Confirmed code or logic issues are promoted to the RCA / Defect Log. All activity on the IBKR paper account unless stated otherwise.*
