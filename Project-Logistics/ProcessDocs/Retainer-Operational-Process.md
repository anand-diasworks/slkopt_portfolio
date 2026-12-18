# Retainer Operational Process

**Project:** Production Support & Enhancements (Monthly Retainer)
**Status:** DRAFT for Anand's review. INTERNAL until reviewed.
**Prepared:** 16-Dec-2026
**Source:** `RetainerContract/Monthly-Retainer-Agreement_updated16Dec2026.docx` (v1.2 with the 16-Dec-2026 tracked changes). Companion file: `Retainer-Process-Docs-and-Deliverables.md`.

**Tags used on each rule:**
- **[C]** comes from the contract.
- **[Y]** is your instruction for this process.
- **[P]** is my proposal to fill a gap. Edit or delete.

**Terms:** *Bucket A* is production operations and support, **Priority 1**. *Bucket B* is enhancements, **Priority 2**. The contract's *P1 to P4* are incident severity levels (Annexure C), which are a different thing from the bucket priorities. This file writes "Priority 1 bucket" and "P1 severity" to keep them apart.

---

## 1. Monthly operating hours

### 1.1 The pool

| Rule | Detail | Tag |
|------|--------|-----|
| Size | 80 Included Hours per billing cycle, one flexible pool. | C |
| Split | The contract sets **no standard split**. 25 support / 55 enhancement hours is indicative only. | C |
| Bucket A | Production operations and support: incidents, defects, monitoring, subscriptions, alerts, Tradier, Stripe, maintenance. Indicative 25 hours. **Priority 1.** | Y |
| Bucket B | Enhancements and feature development, including scoring model enhancements. Indicative 55 hours. **Priority 2.** | Y |
| Monthly priorities | The Parties jointly prioritise the work items each month, and the Provider uses the available hours on those agreed priorities first. | C |
| Day-to-day prioritisation | Chandu does technical triage and prioritisation. | C |

### 1.2 Moving hours between buckets

| Rule | Detail | Tag |
|------|--------|-----|
| Unused Bucket A hours move to Bucket B | Hours not needed for Bucket A in a cycle are used on Bucket B work in the same cycle. | Y |
| Bucket A takes first call | If Bucket A needs more than 25 hours, it draws on the pool and Bucket B shrinks. Bucket B work is re-planned, not dropped without telling the Client. | P |
| Only approved work can absorb hours | Bucket B work needs an estimate approved in writing by Chandu before it starts, so a transfer needs an approved estimate ready to use. | C (B.5) |
| Cycle-close review | Hold a short review about 7 days before cycle end (around the 8th) to decide what moves from Bucket A to Bucket B. Hours cannot be moved after the 14th because they expire. | P |

### 1.3 Expiry

| Rule | Detail | Tag |
|------|--------|-----|
| Expiry | Hours left at the end of the billing cycle (the 14th) **expire**. They do not carry into the next cycle and are not credited or refunded. | Y |
| Contract wording | The contract says unused hours "may expire at the end of each billing period" (Annexure B.2). Treat expiry as the rule and keep the Client's agreement to it on record. | C / P |
| Statement | The monthly timesheet statement shows hours expired per bucket. | P |

### 1.4 Items missing from the list, added from the contract

| Item | Rule | Tag |
|------|------|-----|
| 70-hour notice | The Provider notifies the Client when 70 of the 80 hours are used in a month, with a utilisation breakdown, so the Parties can decide on further work. | C (B.3) |
| Additional Hours | Hours beyond 80 need the Client's **prior written approval**, not to be unreasonably withheld. They are billed at the Additional Hours Rate in Annexure B, on the next monthly invoice. | C (B.4) |
| P1 urgent exception | For a P1 severity incident that needs urgent remediation, the Provider may proceed without waiting for approval if it cannot reasonably be obtained in time, and bills the work as Additional Hours with prompt notice to the Client. | C (B.4) |
| Enhancement estimates | The Provider prepares the estimate. Chandu approves it in writing before work starts. Estimated hours above the available Bucket B hours are Additional Hours. | C (B.5) |
| Change Requests | CR work is outside the Services. It follows the change-request process and needs written approval from the Client's authorised approver. Treat CR hours as Additional Hours unless the Client agrees in the approval to draw them from the pool. | C / P |
| Hypercare | IBKR Phase 1 defect fixes from 15-Dec-2026 to 13-Jan-2027 are non-billable and **not counted** in the 80 hours. Log them with a hypercare flag. | C (D.3) |
| IBKR after hypercare | IBKR defects use the Support Hours (Bucket A) and the Client prioritises them. IBKR enhancements are Change Requests. | C (D.5) |
| Scoring model | Enhancements are Bucket B, estimated and approved from the same pool. Production support and defect fixes are Bucket A. | C (Annexure A section 8) |
| Knowledge transfer | Going forward, onboarding and learning-curve work is covered within the Retainer. The KT effort since 17-Nov-2026 is billed once as an agreed CR from timesheets. | C (B.8) |
| Not defects | Issues caused by IBKR or other third parties, Pre-Existing Conditions, or Client changes are not hypercare defects. Log the cause code. | C (D.4, E.4) |

**Open points:**
1. Which bucket do onboarding and learning-curve hours go in? The contract says they are covered within the Retainer but does not say they count against the 80. Decide and record it.
2. Do CR hours ever draw from the pool? Section 1.4 assumes not, unless agreed.

---

## 2. Operations logging

Everything the team does gets a log entry with an ID. Every timesheet line carries that ID, so hours reconcile to the logs and to the invoice.

| Log | What it records | Process document | Owner (proposed) | Tag |
|-----|-----------------|------------------|------------------|-----|
| **Bucket A log** | Production operations and support work: item, requester, hours, status. | Annexure B (hours); defect-response process | Prasanna (PM) | Y |
| **Bucket B log** | Enhancement items: Client priority, approved estimate, hours used vs estimate, status. | Annexure B; change-request process for estimates | Prasanna (PM) | Y |
| **CR log** | Change Requests: request, estimate, approval date and approver, delivery, sign-off, hours. | **Change-request process** (clause 7) | Prasanna (PM) | Y |
| **Defect log** | Defects with severity, cause code, fix and hours. Hypercare defects flagged non-billable. | **Defect-response process** (Annexure C, D) | Anand (Delivery Head) | Y |
| **Incident log** | Incidents from report to resolution: reported time, acknowledgement, response, resolution, severity. | **Defect-response process** (Annexure C) | Anand (Delivery Head) | Y |
| **Dependency log** | Dependencies on the Client or third parties: owner, due date, impact, escalation route. | **Dependency register** (Annexure E) | Prasanna (PM) | Y |
| **Risk log** | Risks to delivery, schedule, cost and quality: likelihood, impact, mitigation, owner. | **None.** The contract's three process documents do not cover risks. | Anand (Delivery Head) | Y |

**Proposed fields common to all logs [P]:** ID, title, date raised, raised by, owner, status, linked bucket (A or B), hours logged, last update.

**Proposed ID scheme [P]:** `A-001`, `B-001`, `CR-001`, `DEF-001`, `INC-001`, `DEP-001`, `RSK-001`. Number continuously across cycles.

**Specific fields:**
- **Incident:** severity P1 to P4 and the Client's initial rating if re-rated; times of report, acknowledgement and response; linked defect ID.
- **Defect:** cause code with four values: Provider work, third party, Pre-Existing Condition, Client change. Hypercare flag. Linked incident ID. The cause code decides whether the work is billable and counts toward the pool.
- **CR:** approver, approval date, estimate, and a "draws from pool" yes or no.
- **Dependency:** the contract requires owner, due date, impact and escalation route. Seed it with the 16 deferred knowledge-transfer items (Chandu to confirm owners), the P1 first respondent, and system access.
- **Risk seed list from the contract [P]:** IBKR or other third-party policy changes; live-account authentication still under validation; knowledge-transfer gaps (learning-curve window to 14-Jun-2027); Client-side delays; Client-assumed tool and software licensing.

**Gaps to close:**
1. The Risk log has no process document. Either add a short risk section to the dependency register process or keep it as an internal log.
2. Bucket A and B logs are governed only by Annexure B, not by a process document.
3. Where the logs live (Jira, SharePoint, or the existing `Open-and-WIP-Tasks-Tracker`) is undecided. The status notes say Jira is being arranged by Prasanna.

---

## 3. Timesheet reporting

| Report | Audience | Frequency | Content | Tag |
|--------|----------|-----------|---------|-----|
| Team timesheet entry | Team (Anand, Prasanna, Dinesh, Mutyala) | Weekly | Hours per log ID, per bucket. | Y |
| Internal validation | Provider internal | Weekly, after entry | Check IDs, buckets, hypercare and cause flags, and totals. Fix before anything goes to the Client. | Y |
| Client report | Chandu (shekar@sleekoptions.com) | Bi-weekly | Hours used and **hours remaining**, by bucket. | Y |

The contract says timesheets are the record of effort for billing and review (Annexure B.6, G).

**Weekly cadence (proposed) [P]:**
- Entry by Friday end of day IST.
- Validation by the following Monday noon IST.
- The validator is Prasanna. Anand reviews exceptions.

**Bi-weekly Client report [P]:**
- Send two reports per cycle. Report 1 covers the 15th to about the 28th. Report 2 covers the rest of the cycle and is superseded by the monthly statement.
- Content: hours used and remaining against 80, split by Bucket A and B, hours on Change Requests and Additional Hours (with the approval reference), hypercare hours shown separately, and notable open items.

**Hours remaining [Y]:**
- Remaining = 80 minus Bucket A used minus Bucket B used.
- Also show remaining against the indicative 25 and 55.
- Show the forecast to cycle end and any hours at risk of expiring.
- Send the contract's **70-hour notice** the moment 70 is reached (C, B.3). It does not wait for the next bi-weekly report.

**Open points:**
- Fix the weekday and time for entry and validation.
- Fix the bi-weekly dates (for example the 22nd and the 6th) and the method (email or shared sheet).

---

## 4. Billing cycle

**The cycle runs from the 15th to the 14th of each month [Y]**, matching the contract (B.7). The first cycle runs 15-Dec-2026 to 14-Jan-2027.

| Cycle | Start | End | Notes |
|-------|-------|-----|-------|
| 1 | 15-Dec-2026 | 14-Jan-2027 | Hypercare to 13-Jan-2027. First invoice on 15-Dec-2026. |
| 2 | 15-Jan-2027 | 14-Feb-2027 | Learning-curve checkpoint 1 (end of month 2) |
| 3 | 15-Feb-2027 | 14-Mar-2027 | |
| 4 | 15-Mar-2027 | 14-Apr-2027 | Checkpoint 2 (end of month 4) |
| 5 | 15-Apr-2027 | 14-May-2027 | |
| 6 | 15-May-2027 | 14-Jun-2027 | Checkpoint 3 (end of month 6). Learning-curve allowance ends 14-Jun-2027. |
| 7 | 15-Jun-2027 | 14-Jul-2027 | |
| 8 | 15-Jul-2027 | 14-Aug-2027 | |
| 9 | 15-Aug-2027 | 14-Sep-2027 | |
| 10 | 15-Sep-2027 | 14-Oct-2027 | |
| 11 | 15-Oct-2027 | 14-Nov-2027 | |
| 12 | 15-Nov-2027 | 14-Dec-2027 | Term ends 14-Dec-2027 and renews annually. Annual fee review at the anniversary. |

Hours are counted, logged and expire by cycle, not by calendar month.

---

## 5. Monthly invoicing

### 5.1 Set dates

| Step | Date | Detail | Tag |
|------|------|--------|-----|
| Cycle close | 14th | Last day of the cycle. Hours that remain expire. | Y |
| Final timesheet entries | 14th, noon IST | Team enters the last days. | P |
| Final validation | 14th, end of day IST | Prasanna validates and locks the statement. | P |
| **Invoice and statement issued** | **15th** | The invoice for the new cycle, in advance, with the statement for the cycle that just closed. | C |
| Payment due | 30 days from invoice date | For example, an invoice dated 15-Jan-2027 is due 14-Feb-2027. | C |
| Late payment | After the due date | Undisputed unpaid invoices accrue interest. After written notice and a cure period the Provider may suspend non-critical work. P1 support continues. | C (B.10) |

If the 15th falls on a weekend or holiday, date the invoice the 15th and send it the next Business Day [P].

### 5.2 Companion: the monthly timesheet statement

Every invoice goes with the monthly timesheet statement. The contract calls it the monthly hours report (clause 3, B.6, Annexure A Deliverables).

**Contents [P]:**
- The cycle dates.
- Hours per bucket, with entries by log ID, and totals against 80.
- Hours moved from Bucket A to Bucket B.
- Hours expired.
- Hypercare hours, shown separately and not counted.
- Change Request hours with approval references.
- Additional Hours with the written approval reference, or the P1 exception notice.
- Hours remaining at close, which is the hours expired.

**Because the invoice is in advance,** each statement covers the cycle that just closed, and Additional Hours from that cycle go on the **next** invoice (B.4). The first invoice on 15-Dec-2026 has no closed cycle before it. Its first statement therefore accompanies the 15-Jan-2027 invoice. [P]

**Knowledge-transfer charge:** the one-time CR for KT effort since 17-Nov-2026 is billed from timesheets (B.8). The hours figure is still blank in the contract. Decide which invoice carries it. [P]

---

## 6. Invoice

You left this item without detail, so this is drafted from the contract. Edit as needed.

| Field | Content | Tag |
|-------|---------|-----|
| Issuer | DOTWEB IDEAS LLP (Dias.Works) | C |
| Bill to | SLEEKOPTIONS INVESTMENT LLC, for the attention of Shekar Gupta Vinnakota Chandra (shekar@sleekoptions.com) | C |
| Invoice date | The 15th of the month | C |
| Billing period | The cycle the retainer fee covers, for example 15-Jan-2027 to 14-Feb-2027 | C |
| Reference | Monthly Retainer Agreement v1.2, effective 15-Dec-2026. The Phase 1 PO (SOIL-PO-2026-0909-001) is separate and is not invoiced here. | C |
| Line 1 | Retainer fee for the cycle, 80 Included Hours, in advance | C |
| Line 2 | Additional Hours from the previous cycle, with the approval reference and hours | C |
| Line 3 | Approved Change Requests, with CR ID and approval reference | C |
| Taxes | As the contract and tax rules require. See the open point below. | C |
| Payment terms | 30 days from invoice date. Late-payment interest as in B.10. | C |
| Enclosure | The monthly timesheet statement | C |
| Payment details | The Provider's bank details [to add] | P |
| Invoice number | A running series, for example `DWI-SO-2026-001` [P] | P |

**Open points:**
1. **Currency and tax.** The contract bills in Indian rupees with GST added. The workspace convention for Sleek Options is USD only, settled by international wire, with GST not applying to software exports. Settle which governs this retainer before the first invoice template is built. I have left amounts, currency and tax out of this file.
2. **Format.** The invoice and statement go to the Client, so build them as branded HTML and issue them as PDF.

---

## 7. Summary of what to confirm

1. Bucket treatment of onboarding and learning-curve hours (section 1.4).
2. Whether CR hours ever draw from the pool (section 1.4).
3. Where the logs live, and who owns the Risk log (section 2).
4. Weekly and bi-weekly dates and times (section 3).
5. Which invoice carries the knowledge-transfer charge (section 5.2).
6. Currency and tax treatment for the invoice (section 6).
