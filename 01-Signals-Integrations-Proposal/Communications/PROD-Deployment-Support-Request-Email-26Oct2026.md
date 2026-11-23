**To:** shekar@sleekoptions.com
**Cc:** vinod@dwi.agency
**From:** anand@dwi.agency
**Subject:** Sleek Options – Dias Works | Signals Integration – Proposal Request: PROD Deployment Support (Paper Trading)
**Attachment:** Issue-RCA-Impact-STX-Missing-26Oct2026 (Issue / Root Cause / Impact Analysis)

---

Dear Chandu,

Thank you for the quick call today (26-Oct) on the STX observation during paper-trading testing.

**What we saw.** On 26-Oct, symbol **STX** showed an Entry (and Exit 1 + Exit 2) on the Sleek Options portal, but the same trade did **not** appear in the Dev paper-trading logs or the IBKR Portal.

**Root cause (confirmed).** The STX alert was picked up by the **Prod** webhook reader rather than the **Dev** webhook reader. Since the IBKR Integration code runs **only on Dev** (placing orders to the IBKR **paper** account) and Prod has no integration code, no paper order was placed and nothing was logged on Dev or in the IBKR Portal for STX. This is an environment / alert-consumption **visibility** issue — **not** a defect in the alert-to-IBKR mapping or order placement. Confirming the facts across Dev logs, Dev DB, IBKR Portal, and finally Prod logs took roughly **20–30 minutes**.

**Recommendation (as discussed).** Move the integration to run against **PROD while keeping the Paper Trading account** (no real money). This removes the Dev-vs-Prod reader contention that hides trades, consolidates logs in one place, and saves the reconciliation time per occurrence. You and Vardhan (as logs investigator) both proposed proceeding to PROD with the paper account.

**What we are requesting.** To prepare for this, we would like to formally request:

1. **A proposal/approval for PROD deployment support** for the Signals Integration (Phase 1), as discussed today — so we can run the integration on PROD against the paper trading account.
2. **Environment access for Dinesh** to the PROD setup needed to run and operate the integration, if permitted using a secure method.
3. **Logs access** so we can observe alert consumption and order flow directly on PROD.
4. Confirmation that the **paper trading account** (`DUR292360`) remains the execution target on PROD — no real-money trading at this stage.

**A couple of open questions for you:**

- Who owns/controls the **webhook reader(s)** on PROD, and can we ensure a single reader consumes each alert to avoid the duplicate-consumption we saw today? (Meaning, once we move to PROD do we need the DEV reader active?)
- Any constraints or approvals needed on your side (infra, security, or IBKR account configuration) before we deploy to PROD?
- **Dinesh** needs to change the IBKR user configuration during Trade vs Non-Trade hours, which means docker up and down with switching user accounts (Client Account Bhargav shared vs IBKR paper account)

A short Issue / Root Cause / Impact note is attached for your reference. Happy to jump on a quick call to align on the PROD approach and access.

Warm regards,

Anand Kasiraju
Dias.Works
anand@dwi.agency
www.dias.works
