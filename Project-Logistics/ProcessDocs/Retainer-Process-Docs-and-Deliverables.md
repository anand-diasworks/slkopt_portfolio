# Retainer Contract: Process Documents and Deliverables

**Project:** Production Support & Enhancements (Monthly Retainer)
**Status:** DRAFT for Anand's review. INTERNAL until reviewed.
**Prepared:** 16-Dec-2026
**Source:** `RetainerContract/Monthly-Retainer-Agreement_updated16Dec2026.docx` (v1.2 with the tracked changes of 16-Dec-2026 accepted)
**Parties:** DOTWEB IDEAS LLP (Dias.Works), Provider. SLEEKOPTIONS INVESTMENT LLC, Client.

> **How to read the Priority column.** The contract does not assign a priority to each deliverable. It sets severity levels P1 to P4 for incidents (Annexure C) and says the Parties "jointly prioritise" the monthly work items (clause 3, Annexure B.2). The priorities below are **proposed** for your review, not contract text. Edit freely.
>
> **Pending items.** Two Annexure A lines are waiting on Chandu's confirmation (section 3, items 2 and 6). They are shown with their current wording and flagged.

---

## 1. Process Documents (due 25-Dec-2026)

The Provider publishes three Process Documents within 10 days of the Effective Date (15-Dec-2026), so **by 25-Dec-2026** (Annexure A Deliverables, Annexure C.6).

**Rules that apply to all three** (clause 11, Annexure C.6, Annexure F):
- Both Parties approve each document in writing.
- A Process Document cannot change the Agreement. If it conflicts with the Agreement, the Agreement prevails.

| # | Process Document | Purpose | Contract reference | Priority (proposed) | Coverage: what the contract says it must handle |
|---|------------------|---------|--------------------|---------------------|------------------------------------------------|
| 1 | **Change-request process** | Controls work outside the Services. | Clause 7, Annexure B.4, B.5, B.8, D.4, D.5 | High | Workflow of request, estimate, written approval, delivery and sign-off. Work starts only after the Client's authorised approver (Shekar Gupta Vinnakota Chandra, or a delegate named in writing) approves the estimate in writing. The Provider prepares estimates and Chandu approves them. Hours beyond the Included Hours need prior written approval. Covers IBKR enhancements (including multi-user containers), new scope, and any future separately billed knowledge transfer. Also covers how a new request is categorised as an enhancement or a defect. |
| 2 | **Defect-response process** | Sets how defects and incidents are raised, rated and answered. | Clause 4, Annexure C (C.1 to C.6), D.3 to D.5 | High | Severity levels P1 to P4 with response times (see section 4). The Client sets the initial level and the Provider may re-rate it with the Client's agreement. Requests go by email and are handled in Business Hours (9:00 am to 6:00 pm IST, Monday to Friday). No fixed resolution time applies. P1 first respondent, P1 WhatsApp and email groups, and the P1 process. Annexure C.6 says SLA details, including treatment of waiting time, live in this document and the change-request process. Defects caused by third parties, Pre-Existing Conditions or Client changes are not covered as hypercare defects. |
| 3 | **Dependency register** | Records what the Provider needs from the Client and when. | Clause 6, Annexure E, Annexure G | Medium | Each dependency with its owner, due date, impact and escalation route. A delay on the Client's side extends related timelines. Candidate entries from the contract: access to systems, environments and data; Client decisions and approvals; the named P1 first respondent; owners for the 16 deferred knowledge-transfer items (Chandu to confirm); Client-assumed tool, software and plugin licensing. |

**Open points for these three documents** (edit as you decide):
- Who drafts each document, and who signs off on the Client side. The contract names Chandu as day-to-day prioritiser and Shekar Gupta Vinnakota Chandra as approver.
- How waiting time is treated in the defect-response SLA (the contract defers this to the document).
- Whether the dependency register is a living sheet shared on SharePoint, or a controlled document.

---

## 2. Retainer deliverables list (Annexure A, "Deliverables")

| # | Deliverable | Priority (proposed) | Pool | Coverage description |
|---|-------------|---------------------|------|----------------------|
| D1 | Ongoing operational support and issue resolution | High | Support | Day-to-day support across the scope areas in section 3, handled by severity P1 to P4. Requests come by email and are handled in Business Hours. No fixed resolution time. |
| D2 | Incident tracking and resolution reporting | Medium | Support | Records each incident from report to resolution and reports the outcome. The format and cadence are not set in the contract. [Edit: define format and frequency.] |
| D3 | Monthly hours report, sent with each invoice | Medium | Reporting | Timesheet-based report of effort used (Annexure B.6). Also, the Provider notifies the Client when 70 of the 80 Included Hours are used, with a utilisation breakdown (B.3). |
| D4 | Customer onboarding support | Medium | Support | Assists onboarding, account setup and customer-specific settings. **Pending:** the line also says "training on alerts and platform usage"; we have asked Chandu to remove it. |
| D5 | Updated technical and operational documentation | Medium | Support / Enhancement | Operational runbooks, recurring issues and resolutions, onboarding and support procedures, integration and system documentation (Annexure A section 7). |
| D6 | Process Documents (change-request process, defect-response process, dependency register) | High | Support | The three documents in section 1, published by 25-Dec-2026 and approved in writing by both Parties. |

---

## 3. Scope areas behind the deliverables (Annexure A, sections 1 to 10)

Coverage is shown as it reads **after the 16-Dec-2026 changes**. "Pool" shows where the effort counts: the 80 Included Hours are a single flexible pool, with an indicative split of 25 support and 55 enhancement hours (clause 3).

| # | Scope area | Priority (proposed) | Pool | Coverage description |
|---|------------|---------------------|------|----------------------|
| 1 | **Operational support and incident management** | High | Support | Platform monitoring (application health, uptime, performance, API integrations, database, alert-delivery infrastructure) and resolution of production incidents. Login and authentication issues (failures, password resets, lockouts, session and access issues). Database administration (connectivity, data integrity, synchronisation, performance, routine maintenance, backup validation and recovery). |
| 2 | **Subscription and customer account management** | Medium | Support | Subscription support (activation failures, renewals, membership discrepancies, billing-related access, entitlement mappings). New-user support (account creation and activation, provisioning, access). Customer onboarding: account setup and customer-specific settings. **Pending Chandu's confirmation:** removal of "training on alerts and platform usage". |
| 3 | **Alerting system operations** | High | Support / Enhancement | Alert monitoring (generation and delivery, missing, delayed or failed alerts, webhook delivery, notification processing, accuracy and routing). Webhook management (configure, maintain, test, troubleshoot connectivity and authentication). Alert enhancements (reliability and delivery rates, workflow optimisation, new alert features). |
| 4 | **Market symbol and trend management** | Medium | Support / Enhancement | Symbol onboarding: onboard symbols approved by Sleek Options and validate data feeds and alert functionality. Trading-strategy support: implement new alert criteria defined by Sleek Options requirements, configure symbol-specific thresholds, validate performance of new symbols. *Changed 16-Dec: researching trends and opportunities removed (a business function); "defined by Sleek Options" added.* |
| 5 | **Tradier integration management** | Medium | Support | Customer brokerage onboarding (Tradier account integration, access, API authorisation, connectivity). Tradier alert access (enable alert services, configure Tradier webhooks, validate end-to-end delivery, maintain the integration). Existing Tradier support is in scope; new third-party integrations are not. |
| 6 | **Payment processing and billing support** | Medium | Support | Stripe operations: issues solely caused by Stripe API failures related to payment processing; troubleshoot failed payments and checkout, resolve subscription billing failures, investigate Stripe webhook sync, support reconciliation. *Changed 16-Dec: narrowed to Stripe API failures; "monitor" removed.* **Pending Chandu's confirmation:** "Billing issue resolution" (customer payment issues, approved refunds, duplicate charges, subscription state sync). We have asked him to limit it to technical issues such as subscription sync after payment events. |
| 7 | **System maintenance and continuous improvement** | Medium | Support / Enhancement | Platform maintenance (routine maintenance, security patches and updates, deployment and release support, infrastructure health). Performance optimisation (responsiveness, database and API performance, proactive monitoring). Documentation (runbooks, recurring issues, onboarding and support procedures, integration and system docs). |
| 8 | **Scoring model** | Medium | Enhancement | Maintain the existing code and make code-level enhancements to the alert scoring model, which is Sleek Options owned intellectual property (profit-bucket score and AI confidence indicator). Dotweb Ideas LLP does not own, change or recommend changes to the model itself. Enhancements are estimated and approved under Annexure B from the same pool of hours. Production support and defect fixes count as support work. *Changed 16-Dec.* |
| 9 | **IBKR integration (after Phase 1)** | High until 13-Jan-2027, then as the Client prioritises | Hypercare (non-billable), then Support | Fix defects in the Phase 1 IBKR integration. During hypercare (15-Dec-2026 to 13-Jan-2027) this is non-billable and not counted in Included Hours. After hypercare, IBKR defects use the Support Hours, prioritised by the Client (Chandu). IBKR enhancements, including multi-user containers, are Change Requests reconciled with the Phase 1 PO scope. The live-account authentication approach (private-key method) is under validation; its treatment is confirmed after testing. |
| 10 | **Onboarding and knowledge transfer** | Medium | Within the Retainer | Platform familiarisation, codebase review and working through transition gaps. This does not waive the Provider's responsibility for the agreed Services or Service Levels. A learning-curve allowance runs up to 14-Jun-2027 with checkpoints at the end of months 2, 4 and 6 (Annexure E). |

### Out of scope (Annexure A)

New modules, major architecture changes, third-party integrations, new IBKR capabilities, infrastructure migrations, and **ML Strategy and related recommendations**. The first five can be delivered as Change Requests. ML Strategy and related recommendations cannot (*changed 16-Dec*).

---

## 4. Priority reference: severity levels and response times (Annexure C.1)

| Level | Definition | Response |
|-------|------------|----------|
| P1 Critical | Production down or unusable, data loss or a security incident, with no workaround. Examples: alerts not generated or published, critical batch job cannot run, website or API unavailable, order placement fails for all users. | Acknowledge within 1 Business Hour; respond within 4 Business Hours |
| P2 High | A major function seriously degraded or failing for a subset of users or symbols, or alerts or data materially wrong, with only a difficult workaround. | 1 Business Day |
| P3 Medium | A function impaired or behaving incorrectly with a reasonable workaround. Limited business impact. | 2 Business Days |
| P4 Low | Minor or cosmetic issue, question, documentation request or small improvement, with no business impact. | Planned sprint |

Support is raised by email and handled in Business Hours (9:00 am to 6:00 pm IST, Monday to Friday). Outside Business Hours the Client's P1 first respondent manages P1 incidents until the Provider's next Business Hour. A 24x7 arrangement is scoped and priced separately if the Client wants one.

---

## 5. Items for your review

1. The priorities in this file are proposals. The contract only sets P1 to P4 severity and joint monthly prioritisation.
2. Deliverables D2 (incident tracking and reporting) and D5 (documentation) have no format, cadence or owner in the contract. Add them if you want them in the Process Documents.
3. Sections 3 (items 2 and 6) change again once Chandu replies on training and billing wording. Update this file at that point.
4. The Indian-rupee fees, billing and rate terms are in Annexure B and are not repeated here.
