# Scope of Work — Combined Tracks

**Project:** SleekOptions Platform Operations, Support & Maintenance
**Client:** Sleek Options
**Service Provider:** Dias.Works
**Date:** 19 July 2026
**Version:** 1.0 — Draft for Estimation
**Reference:** Scope of Work — SleekOptions Platform Operations, Support & Maintenance (received from Sleek Options)

---

## 1. Overview

This document restructures the SleekOptions engagement into two clearly defined tracks to enable accurate estimation, resource planning, and commercial alignment.

| Track | Focus | Nature |
|-------|-------|--------|
| Track 1 | Maintenance & Operations | Ongoing, BAU (Business as Usual) |
| Track 2 | Feature-Based Development | Planned, Sprint-driven |

Both tracks operate concurrently, with Track 2 utilizing capacity available outside Track 1 production maintenance commitments.

---

## 2. Track 1 — Maintenance & Operations

Track 1 covers the full lifecycle of operational ownership: transition, stabilization, and ongoing production maintenance.

---

### 2.1 Phase 1: Handoff & Knowledge Transition

**Objective:** Acquire complete understanding of the SleekOptions platform to independently operate and maintain it.

| # | Activity | Deliverable |
|---|----------|-------------|
| 1.1 | Technology stack walkthrough (GoDaddy, Azure, .NET, SQL Server, DBMart) | Tech stack documentation / notes |
| 1.2 | Business domain knowledge transfer (options trading, alert logic, subscription model, Tradier integration) | Domain knowledge document |
| 1.3 | Codebase handover — Git repository access, code walkthrough, architecture review | Codebase familiarity sign-off |
| 1.4 | Environment access provisioning (hosting, cloud, database, payment systems, monitoring tools) | Access checklist — all environments |
| 1.5 | Existing documentation review (if available) | Gap analysis on documentation |
| 1.6 | Shadow period — observe current operations alongside Sleek Options team | Transition readiness confirmation |

**Dependencies (from Sleek Options):**
- Git repository access
- Environment credentials and access
- Availability of Sleek Options personnel for knowledge transfer sessions
- Existing documentation, SOPs, runbooks (if any)

---

### 2.2 Phase 2: SOPs, SLAs & Access Transition

**Objective:** Establish operational governance, define service boundaries, and formalize support processes.

| # | Activity | Deliverable |
|---|----------|-------------|
| 2.1 | Define or adopt Standard Operating Procedures (SOPs) for: platform monitoring, incident management, deployment, maintenance | SOP document |
| 2.2 | Formalize Service Level Agreements (SLAs) with response/resolution targets | SLA matrix (aligned to P1/P2/P3 from SOW) |
| 2.3 | Establish support communication channels and escalation matrix | Support process document |
| 2.4 | Set up incident tracking and reporting mechanism | Tooling setup + process document |
| 2.5 | Define governance structure — reporting cadence, review forums, stakeholder communication | Governance plan |
| 2.6 | Complete access transition — Dias.Works assumes operational ownership | Formal handover sign-off |

**SLA Framework (as defined in SOW):**

| Priority | Condition | Target Response Time |
|----------|-----------|---------------------|
| P1 — Critical | Platform unavailable, login/alert/payment outage | Within 1 hour |
| P2 — High | Subscription failures, DB degradation, integration failures, onboarding failures | Within 4 hours |
| P3 — Standard | Customer support requests, symbol onboarding, minor enhancements | TBD (clarification requested) |

---

### 2.3 Phase 3: Production Maintenance (Ongoing)

**Objective:** Ensure platform stability, resolve production issues, and deliver minor enhancements on an ongoing basis.

#### 2.3.1 Platform Monitoring & Incident Management

| # | Activity |
|---|----------|
| 3.1 | Application health, uptime, and performance monitoring |
| 3.2 | API integration and service dependency monitoring |
| 3.3 | Database availability and performance monitoring |
| 3.4 | Alert delivery infrastructure monitoring |
| 3.5 | Incident identification, triage, and resolution |

#### 2.3.2 User Login & Authentication Support

| # | Activity |
|---|----------|
| 3.6 | Login failure investigation and resolution |
| 3.7 | Authentication/authorization troubleshooting |
| 3.8 | Password reset and account access support |
| 3.9 | Account lockout and session management |

#### 2.3.3 Database Administration & Support

| # | Activity |
|---|----------|
| 3.10 | Database connectivity and synchronization issue resolution |
| 3.11 | Performance monitoring and query optimization |
| 3.12 | Routine database maintenance |
| 3.13 | Backup validation and recovery support |

#### 2.3.4 Subscription & Customer Account Management

| # | Activity |
|---|----------|
| 3.14 | Subscription activation, renewal, and entitlement issues |
| 3.15 | New user account creation and onboarding issues |
| 3.16 | Membership status and billing-related access issues |

#### 2.3.5 Alerting System Operations

| # | Activity |
|---|----------|
| 3.17 | Alert generation and delivery monitoring |
| 3.18 | Missing, delayed, or failed alert investigation |
| 3.19 | Webhook delivery troubleshooting and maintenance |
| 3.20 | Notification processing issue resolution |

#### 2.3.6 Tradier Integration Support

| # | Activity |
|---|----------|
| 3.21 | Customer brokerage onboarding assistance |
| 3.22 | API authorization and connectivity troubleshooting |
| 3.23 | Alert access and webhook integration maintenance |

#### 2.3.7 Payment Processing & Billing Support (Stripe)

| # | Activity |
|---|----------|
| 3.24 | Payment processing monitoring and failed payment resolution |
| 3.25 | Webhook synchronization between Stripe and platform |
| 3.26 | Customer billing issue resolution (refunds, duplicates, discrepancies) |
| 3.27 | Subscription state synchronization after payment events |

#### 2.3.8 Symbol Onboarding & Market Support

| # | Activity |
|---|----------|
| 3.28 | New symbol research, identification, and onboarding |
| 3.29 | Data feed validation for onboarded symbols |
| 3.30 | Alert criteria and threshold configuration for symbols |

#### 2.3.9 System Maintenance

| # | Activity |
|---|----------|
| 3.31 | Routine application maintenance |
| 3.32 | Security patches and updates |
| 3.33 | Deployment support and production releases |
| 3.34 | Infrastructure health monitoring |

#### 2.3.10 Bug Fixes

| # | Activity |
|---|----------|
| 3.35 | Production bug investigation and resolution |
| 3.36 | Root cause analysis and preventive action |

#### 2.3.11 Minor Enhancements

| # | Activity |
|---|----------|
| 3.37 | Minor platform enhancements (< threshold effort, no sprint planning required) |
| 3.38 | Configuration changes and adjustments |

#### 2.3.12 Documentation (Ongoing)

| # | Activity |
|---|----------|
| 3.39 | Maintain operational runbooks |
| 3.40 | Document recurring issues and resolutions |
| 3.41 | Update integration and system documentation |

---

### Deliverables Timeline (Gantt View)

| Deliverable | Track | M1 | M2 | M3 | M4 | M5 | M6 | M7+ |
|-------------|:-----:|:--:|:--:|:--:|:--:|:--:|:--:|:---:|
| **Phase 1 — Handoff & KT** | | | | | | | | |
| KT sessions & documentation | T1 | ██ | ▓░ | | | | | |
| Task backlog creation | T1 | ██ | | | | | | |
| **Phase 2 — SOPs & Transition** | | | | | | | | |
| SOPs, SLA matrix, governance plan | T1 | | ██ | | | | | |
| Operational ownership sign-off | T1 | | ██ | | | | | |
| **Phase 3 — Production Maintenance** | | | | | | | | |
| Ongoing operational support & incidents | T1 | | | ██ | ██ | ██ | ██ | →→ |
| Monthly operational health review | T1 | | | ◆ | ◆ | ◆ | ◆ | →→ |
| Incident tracking & resolution reporting | T1 | | | ◆ | ◆ | ◆ | ◆ | →→ |
| Platform monitoring & alerting | T1 | | | ██ | ██ | ██ | ██ | →→ |
| Updated technical & ops documentation | T1 | | | ░░ | ░░ | ░░ | ░░ | →→ |
| **Track 2 — Feature Development** | | | | | | | | |
| F4 — DB Performance Optimization | T2 | | | ██ | | | | |
| F1 — Tradier API Signals | T2 | | | | ██ | ██ | | |
| F2 — Website Migration & Decommission | T2 | | | | | | ██ | →→ |
| F3 — Infrastructure Migration | T2 | | | | | | | →→ |
| Sprint planning & review reports | T2 | | | ◆ | ◆ | ◆ | ◆ | →→ |
| Feature documentation updates | T2 | | | ░░ | ░░ | ░░ | ░░ | →→ |

**Legend:** ██ = Active work | ▓░ = Wrap-up | ◆ = Periodic deliverable | ░░ = Ongoing | →→ = Continues beyond | M = Month | Timeline based on Kiro-driven model

---

### Track 1 — Deliverables Summary

| # | Deliverable | Frequency |
|---|-------------|-----------|
| 1 | Ongoing operational support and issue resolution | Continuous |
| 2 | Monthly operational health review | Monthly |
| 3 | Incident tracking and resolution reporting | Monthly |
| 4 | Customer onboarding support | As needed |
| 5 | Tradier integration support | As needed |
| 6 | Stripe payment system support | As needed |
| 7 | Alerting system maintenance | Continuous |
| 8 | Symbol onboarding and market trend support | As needed |
| 9 | Performance and reliability improvements | Ongoing |
| 10 | Updated technical and operational documentation | Ongoing |

---

## 3. Track 2 — Feature-Based Development

Track 2 covers planned feature development that goes beyond minor enhancements. This track operates during capacity available outside Track 1 production maintenance commitments.

---

### 3.1 Operating Model

| Aspect | Detail |
|--------|--------|
| Planning | Sprint-based planning (sprint duration TBD — recommend 2 weeks) |
| Scheduling | Planned during off-time from production maintenance |
| Prioritization | Feature backlog maintained and prioritized by Sleek Options |
| Estimation | Each feature estimated individually before sprint commitment |
| Delivery | Incremental delivery per sprint cycle |
| Acceptance | Feature acceptance by Sleek Options upon sprint completion |

---

### 3.2 Feature Development Lifecycle

| Phase | Activity | Deliverable |
|-------|----------|-------------|
| Intake | Feature request received from Sleek Options | Feature request (documented) |
| Analysis | Requirements analysis, feasibility assessment, effort estimation | Estimate + approach document |
| Planning | Sprint planning — features selected based on priority and available capacity | Sprint backlog |
| Execution | Design, development, testing | Working feature |
| Deployment | Release to production | Deployment confirmation |
| Review | Sprint review and retrospective | Sprint report |

---

### 3.3 Scope Categories (Indicative — Features to be estimated individually)

Based on the SOW and platform context, feature development may include but is not limited to:

| Category | Examples |
|----------|----------|
| Alert Enhancements | New alert types, improved delivery mechanisms, routing logic enhancements |
| Platform Improvements | UI/UX improvements, performance optimization beyond BAU, new integrations |
| Subscription & Billing | New plan types, billing workflow changes, payment provider enhancements |
| Tradier Integration | New brokerage features, expanded API capabilities |
| Reporting & Analytics | New dashboards, reporting features, customer analytics |
| Customer Onboarding | Automated onboarding workflows, self-service capabilities |
| B2B Features | Multi-tenant capabilities, enterprise features (aligned with business transition) |

---

### 3.4 Estimation Approach

Each feature request will be estimated using:

| Parameter | Detail |
|-----------|--------|
| Effort | Story points or hours (per feature) |
| Complexity | Low / Medium / High |
| Dependencies | Internal (platform) or external (third-party APIs, data providers) |
| Sprint fit | Number of sprints required |

---

### Track 2 — Deliverables Summary

| # | Deliverable | Frequency |
|---|-------------|-----------|
| 1 | Sprint planning output (backlog, committed items) | Per sprint |
| 2 | Working features deployed to production | Per sprint |
| 3 | Sprint review report | Per sprint |
| 4 | Updated documentation for delivered features | Per sprint |

---

## 4. Track Interaction & Resource Model

| Aspect | Detail |
|--------|--------|
| Priority | Track 1 (production maintenance) always takes priority over Track 2 |
| Capacity allocation | Track 2 utilizes remaining capacity after Track 1 commitments |
| Escalation | If a P1/P2 incident occurs during sprint execution, Track 2 work may be paused |
| Transparency | Monthly report to cover both tracks — maintenance health + feature progress |

---

## 5. Estimation Framework

This document is structured to enable estimation at the following levels:

| Level | Scope | How to Estimate |
|-------|-------|-----------------|
| **Track 1 — Phase 1** | Handoff & Knowledge Transition | One-time effort (hours/days) |
| **Track 1 — Phase 2** | SOPs, SLAs, Access Transition | One-time effort (hours/days) |
| **Track 1 — Phase 3** | Ongoing Maintenance | Monthly recurring effort (hours/month) |
| **Track 2** | Feature Development | Per-feature estimation (hours or story points per sprint) |

### Suggested Estimation Steps

1. **Estimate Phase 1 + Phase 2** as a one-time transition cost.
2. **Estimate Phase 3** as a monthly operational cost (hours/month × rate).
3. **Estimate Track 2** on a per-sprint or per-feature basis, billed separately or as part of a blended monthly rate.

---

## 6. Assumptions

- Sleek Options will provide timely access to personnel, systems, and documentation for knowledge transition.
- Track 1 Phase 1 and Phase 2 are prerequisites before assuming full operational ownership.
- Feature requests (Track 2) will be documented and prioritized by Sleek Options before sprint planning.
- Track 2 capacity is variable and dependent on Track 1 load.
- Statement of Work preparation is subject to availability of scope and budget.
- Cloud migration from Azure and platform modernization are future independent projects and are not in scope.

---

## 7. Open Items / Clarifications Required

| # | Item | Status |
|---|------|--------|
| 1 | P3 response time target (undefined in current SOW) | Pending from Sleek Options |
| 2 | Historical volume of support issues | Pending from Sleek Options |
| 3 | Existing SOPs, runbooks, documentation availability | Pending from Sleek Options |
| 4 | Customer onboarding training material for knowledge transition | Pending from Sleek Options |
| 5 | Symbol data sourcing, provisioning mechanism, and approval ownership | Pending from Sleek Options |
| 6 | Support communication channel and escalation matrix | Pending from Sleek Options |
| 7 | Budget indication | Pending from Sleek Options |
| 8 | Hand-off timeline and availability of Sleek Options personnel | Pending from Sleek Options |
| 9 | Sprint duration preference for Track 2 | To be agreed mutually |
| 10 | Threshold for "minor enhancement" (Track 1) vs "feature" (Track 2) | To be agreed mutually |

---

## 8. Next Steps

1. Sleek Options to provide clarifications on open items (Section 7).
2. Dias.Works to prepare effort estimates per track based on clarifications received.
3. Arrive at commercial terms (monthly cost, one-time transition cost, feature-based billing).
4. Prepare formal Statement of Work for sign-off.
5. Initiate Track 1 Phase 1 (Handoff & Knowledge Transition) upon agreement.

---

**Dias.Works**
