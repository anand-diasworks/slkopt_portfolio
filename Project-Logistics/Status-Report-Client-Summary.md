# Status Report: Client Summary (Email and WhatsApp)

**Source:** `Open-and-WIP-Tasks-Tracker.csv` (synced with the team responses file).
**Audience:** Sleek Options (Chandu, Bhargav).
**Placeholders:** replace `[date]` before sending.
**Left out on purpose:** pending payment chase (SI-13), account identifiers, internal notes, and item-level detail already in the tracker.

---

## MODE 1: EMAIL

**Subject:** Status update: Signals Integration, Scoring, Production Support and KT closure | [date]

Hi Chandu, Hi Bhargav,

Here is the summary across our workstreams, with the decisions we need from you at the end.

**1. Signals Integration**
- **Customer paper trading on Production:** live for a customer account, one user in one container. Ready for your review to close.
- **Order handling fixes:** done. The "both sides" rejects on exits (MRK, AMD, TAP) are now retried up to 3 times so the sell goes through once the buy fills. Exit size is capped at the open quantity. Only buys accepted by IBKR count before an exit. The RY contract lookup now picks the US-listed underlying. MS and AU/GE strikes and expiries were not available at IBKR, so no order was placed and nothing was substituted, as agreed. Deployed in Dev. Production deploy is planned for the weekend of 12 and 13 Dec.
- **Alerts on the website versus orders:** no mismatch found. For 30 Nov to 4 Dec, 195 of 195 website alerts reached the trading system. The gap to orders is by design: 90 straddle legs skipped (straddle trading is off), 19 alerts under $5, and 5 not executed because IBKR had no contract for that strike and expiry. Of 86 alerts allowed to trade, 81 were sent. We will keep monitoring this daily.
- **Symbol scope:** all alerts go to IBKR, with only the $5 price filter, as Bhargav decided. Deployed in Dev, with the Production deploy on the same weekend. We still need to reword the 12-ticker note in the scope documents.
- **Gateway restart and health:** in progress. Auto-login, login watch and restart on crash are done. Still to do: schedule a daily restart before market open and a weekly one, health checks, and alerts to the team. IBKR reset times are still to be confirmed.
- **Live accounts and multi-user:** blocked. IBKR does not currently provide a 2FA secret key for live accounts, so automated login and the related research cannot proceed for live accounts. We proceed with the multi-user container approach for paper accounts only, to be raised as a change request.

**2. Scoring**
- **Local run:** complete. We checked the prediction API on 16 sample alerts, converted the raw score to the 1 to 5 scale, and reviewed the model file.
- **Deployment and design:** the hosting options and the approach to scoring each alert without delaying it are being written up by Dinesh and Prakyath, and will be shared. Deployment follows.
- **Estimate:** approach and effort estimate in progress, due 08-Dec.
- **Requirements session:** we need a short session with Bhargav on the score definition, the Score = 1 filter rule, what "filter out" means, where it applies, and what happens when an alert has no score.
- **Access:** the training notebook and data-set query are pending the NDA.

**3. Production Support**
- **Retainer contract:** draft under internal review. Vinod will send it to Bhargav by email for digital sign-off, target 10-Dec.
- **NDA:** in progress, target 12-Dec.
- **Pre-market table cleanup:** not started. The page has worked since the manual clean-up on 17 Nov, but a scheduled daily clean-up is still needed to prevent a repeat.
- **Monitoring and alerting for batch jobs:** a proposal is drafted. It adds an external job-status check every 15 minutes, data-freshness checks, log retention and a daily summary, without changing the jobs.
- **Improvement backlog from KT** (website polling, driver job coupling, expired-subscription procedure): open.
- **Closed:** security review acknowledged as part of Production Support enhancements, and symbol clean-up done.
- **Jira:** account and backlog to be set up, target 12-Dec.

**4. KT Closure**
- KT sessions were held on 17, 18 and 21 Nov. The KT questionnaire is with Chandu for review and closure. It also covers the undocumented stored procedures, and the retainer contract will record the time allowed for gaps.
- **From Vardhan:** list of batch jobs with full IDs and purposes, code and repository names, existing batch job documentation, another Event Viewer example, and the "Adding symbols" document. Target 09-Dec.
- **From Sleek Options:** descriptions of what each stored procedure, table and view does, and which are live. This knowledge sits with your team, so we cannot start until we receive it.
- The action tracker is set up on SharePoint.

**Decisions and inputs we need**
1. Review and close the customer paper trading item, and the symbol scope item.
2. Straddle trading: switch on or keep off?
3. Hosting decision for per-user containers: Container Apps or another option.
4. Approval to raise the multi-user work (paper accounts) as a change request.
5. A session with Bhargav on the scoring filter requirements.
6. Review and closure of the KT questionnaire, and the stored procedure, table and view descriptions.
7. Sign-off of the retainer contract and the NDA.

Regards,
Anand

---

## MODE 2: WHATSAPP

*Status update 08-Dec-2026*

*Signals Integration*
- Paper trading live for one customer in place (single user mode). Alerts monitoring in place. 
- Observation for week (30-Nov to 4-Dec): 195 of 195 website alerts reached trading. Skipped orders is by design (straddles off, under $5, no IBKR contract found). Please find the Report attached.
- A few defects identified in Order placments - fixes done. Dev deployment completed, Prod planned for Sat, 12-Dec.
- Multi-user Development:
- Gateway restarts and health checks in progress.
- Live accounts blocked: IBKR gives no 2FA secret key. Multi-user development continues ahead with paper trading accounts.

*Scoring*
- Local run done (16 sample alerts, 1 to 5 scale) worked.
- Hosting options to be discussed with Chandu 
- Design and estimates note due today (8 Dec).
- May need a clarifications session based on questions from team.
- Notebook access pending due to NDA sign-off.

*Production Support*
- Pending Retainer contract with Bhargav for sign-off, target 10th/12th Dec.

*KT Closure*
- KT questionnaire is in review with Chandu for closure.
- Vardhan's tasks - Open items tracked for Production job files location, repo names, docs etc: target 9 Dec.
- Need descriptions of stored procedures, tables and views from Vardhan/Chandu.

*Action Items in focus*
1. IBKR Multi-user Hosting: Container Apps or other? Planning for a review meeting with Chandu
2. Clear and close KT questionnaire and DB object (stored procs, tables) descriptions.
3. Sign retainer contract and NDA.
4. Stock alerts document and ML modeling review/analysis in-progress. 
