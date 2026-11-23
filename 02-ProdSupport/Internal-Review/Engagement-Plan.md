# SleekOptions — Engagement Plan

**Project:** SleekOptions Platform Operations, Support & Maintenance  
**Client:** Sleek Options  
**Service Provider:** Dias.Works  
**Date:** 27 July 2026  
**Version:** 1.0 — Draft

---

## 1. Planning Context

| Parameter | Detail |
|-----------|--------|
| Track 1 nature | Low-volume maintenance — production tickets, monitoring, minor fixes |
| Track 2 nature | Planned, sized feature work — sprint-driven |
| Capacity model | Track 2 fills Track 1 idle time; Track 1 always takes priority |
| Implication | Single resource pool serves both tracks; Track 2 throughput is variable based on Track 1 load |

---

## 2. Work Breakdown

### Track 1 — Maintenance & Operations

| Phase | Work Items | Type | Duration Estimate |
|-------|-----------|------|-------------------|
| Phase 1: Handoff & KT | Tech stack walkthrough, domain KT, codebase handover, environment access, documentation review, shadow period, **KT documentation delivery**, **task backlog creation** | One-time | 2–3 weeks |
| Phase 2: SOPs & Transition | SOPs, SLAs, escalation matrix, incident tracking setup, governance, ownership transition | One-time | 1–2 weeks |
| Phase 3: Production Maintenance | Monitoring, auth support, DB admin, subscriptions, alerting, Tradier, Stripe, symbols, system maintenance, bug fixes, minor enhancements, documentation | Ongoing (monthly) | Continuous |

**Estimated ongoing Track 1 effort:** Low volume — estimated 30–40% of available capacity (based on assumption of low ticket volume; to be validated with historical data from Sleek Options).

#### KT Documentation Plan

A structured KT documentation deliverable will be produced during Phase 1 to capture all transferred knowledge in a referenceable format.

| # | KT Document | Content | Owner |
|---|-------------|---------|-------|
| 1 | Technology Landscape | Architecture diagram, tech stack details, hosting/infra topology, environments | Dias.Works (with Sleek Options input) |
| 2 | Business Domain Guide | Options trading domain, alert logic, subscription model, signal workflow, Tradier integration flow | Dias.Works (with Sleek Options input) |
| 3 | Codebase Overview | Repository structure, module responsibilities, build/deploy process, key configuration | Dias.Works |
| 4 | Environment & Access Register | All environments, credentials vault reference, access levels, tools in use | Dias.Works |
| 5 | Operational Runbook (Initial) | Monitoring checks, incident response steps, known issues, escalation paths | Dias.Works |
| 6 | Gap Analysis | Documentation gaps identified, missing SOPs, undocumented processes | Dias.Works |

**Completion criteria:** KT documentation reviewed and accepted by both parties before Phase 2 begins.

#### Task Backlog Creation

During Phase 1, existing production tickets (defects, support requests, pending items) will be captured into a formal backlog.

| # | Activity | Output |
|---|----------|--------|
| 1 | Inventory all open/pending production tickets from Sleek Options | Raw ticket list |
| 2 | Classify tickets by type (defect, support, enhancement, operational) | Categorized backlog |
| 3 | Prioritize backlog items (P1/P2/P3 aligned with SLA framework) | Prioritized backlog |
| 4 | Estimate effort for backlog items | Sized backlog (ready for Phase 3 execution) |
| 5 | Identify items that qualify as Track 2 features (above threshold) | Track 2 candidate list |

**Outcome:** A clean, prioritized, and sized backlog that feeds directly into Track 1 Phase 3 execution and informs Track 2 sprint planning.

---

### Track 2 — Feature-Based Development

| # | Feature | Description | Complexity | Dependencies |
|---|---------|-------------|------------|--------------|
| F1 | Focus Symbol Signals via Tradier API | Send focused symbol signals to Tradier via API integration | Medium | Tradier API documentation, existing alert logic, API auth setup |
| F2 | Legacy Website Migration | Move all legacy pages to new website and decommission old website | High | Current site inventory, new platform setup, content migration, DNS cutover |
| F3 | Infrastructure Migration | Move infrastructure to low-cost environment (away from Azure) | High | Target platform selection, architecture redesign, data migration, DNS/SSL, testing |
| F4 | DB Performance Optimization | Improve database performance (query optimization, indexing, architecture) | Medium | Current DB profiling, slow query analysis, schema review |

---

## 3. Timeline by Tracks

### Phase View

```
Week 1–3    : Track 1 Phase 1 (Handoff & KT)
Week 3–4    : Track 1 Phase 2 (SOPs, SLAs, Transition)
Week 5+     : Track 1 Phase 3 (Ongoing Maintenance) — continuous
```

### Track 2 Sprint Plan (starts after Phase 2 completion)

| Sprint | Duration | Feature | Rationale |
|--------|----------|---------|-----------|
| Sprint 1 | 2 weeks | F4 — DB Performance | Quick win; improves platform stability; supports Track 1 maintenance; low dependency |
| Sprint 2–3 | 4 weeks | F1 — Tradier API Signals | Core business value; builds on domain knowledge from KT; medium complexity |
| Sprint 4–7 | 8 weeks | F2 — Legacy Website Migration | High effort; requires content audit, design, migration, testing, decommission |
| Sprint 8–11 | 8 weeks | F3 — Infrastructure Migration | Highest risk; planned last to allow stabilization on current infra; requires architecture decisions |

**Total estimated Track 2 timeline:** ~22 weeks (assuming 60% capacity available after Track 1)

### Combined Timeline View

```
Month 1     : [Track 1: Phase 1 + 2] [Track 2: —]
Month 2     : [Track 1: Phase 3 ongoing] [Track 2: Sprint 1 — DB Performance]
Month 2–3   : [Track 1: Phase 3 ongoing] [Track 2: Sprint 2–3 — Tradier API]
Month 3–5   : [Track 1: Phase 3 ongoing] [Track 2: Sprint 4–7 — Website Migration]
Month 5–7   : [Track 1: Phase 3 ongoing] [Track 2: Sprint 8–11 — Infra Migration]
```

---

## 4. Resource & Skill Requirements

### Resource Utilization Plan

| Phase | Sleek Options Resource | Dias.Works Resource | Notes |
|-------|----------------------|--------------------:|-------|
| Phase 1: Handoff & KT | **Primary** — leads KT sessions, provides documentation, demos systems | Shadow / absorb — documents, asks, learns | Sleek Options drives; Dias.Works ramps up |
| Phase 2: SOPs & Transition | Support — validates SOPs, confirms processes | **Primary** — drafts SOPs, sets up tooling, formalizes governance | Handover of ownership in progress |
| Phase 3: Production Maintenance | Escalation only — available for domain questions | **Primary** — handles all BAU tickets | Dias.Works fully owns operations |
| Track 2: Feature Development | Product owner — prioritizes, accepts features | **Primary** — designs, develops, deploys | Standard sprint model |

### Core Team

| Role | Skills Required | Track Coverage | Allocation |
|------|----------------|----------------|------------|
| Full-Stack Developer (Dias.Works) | .NET, SQL Server, React (for new site), API integrations | Track 1 + Track 2 | Full-time |
| DevOps / Infra Engineer (Dias.Works) | Azure, hosting platforms, CI/CD, DNS, SSL, monitoring setup | Track 1 (Phase 1–2) + Track 2 (F3) | Part-time / Sprint-based |
| KT Lead (Sleek Options) | Platform domain, existing codebase, infra, business rules | Track 1 (Phase 1–2) | Primary during KT, then on-call |

### Skill Matrix by Feature

| Feature | Primary Skills | Secondary Skills |
|---------|---------------|------------------|
| F1 — Tradier API Signals | .NET, REST API, Tradier API, webhook/event logic | Testing, API security |
| F2 — Legacy Website Migration | .NET, React/HTML, content management, DNS | SEO, QA, redirect mapping |
| F3 — Infrastructure Migration | Cloud architecture, hosting platforms, DevOps, data migration | Security, networking, cost analysis |
| F4 — DB Performance | SQL Server, query tuning, indexing, profiling | Schema design, caching strategies |

### Resource Model

| Scenario | Resources | Monthly Capacity |
|----------|-----------|------------------|
| Minimum viable | 1 Full-Stack Developer (Dias.Works) + 1 KT Lead (Sleek Options, Phase 1–2 only) | ~160 hrs/month (Track 1: ~50–60 hrs, Track 2: ~100 hrs) |
| Recommended | 1 Full-Stack Dev + 1 DevOps part-time (Dias.Works) + 1 KT Lead (Sleek Options, Phase 1–2) | ~200 hrs/month combined |

---

## 5. Shared Responsibility Model

### Responsibility Matrix (RACI by Activity Area)

| Activity Area | Sleek Options | Dias.Works | Notes |
|---------------|:------------:|:----------:|-------|
| **Track 1 — Phase 1: KT** | | | |
| KT session delivery | R, A | C, I | Sleek Options leads sessions |
| KT documentation | C | R, A | Dias.Works documents; Sleek Options validates |
| Environment access provisioning | R, A | I | Sleek Options grants access |
| Task backlog handover (existing tickets) | R, A | C | Sleek Options provides; Dias.Works categorizes |
| **Track 1 — Phase 2: Transition** | | | |
| SOP creation | C | R, A | Dias.Works drafts; Sleek Options reviews |
| SLA agreement | A | R | Dias.Works proposes; Sleek Options approves |
| Governance & reporting structure | A | R | Mutually agreed |
| **Track 1 — Phase 3: Ongoing Maintenance** | | | |
| Platform monitoring | I | R, A | Dias.Works owns; Sleek Options informed on incidents |
| Incident resolution (P1/P2) | C | R, A | Dias.Works resolves; Sleek Options consulted for domain decisions |
| Incident resolution (P3) | I | R, A | Dias.Works resolves autonomously |
| Customer communication (support issues) | A | R | Dias.Works executes; Sleek Options approves customer-facing comms |
| Refunds / billing adjustments | A | R | Dias.Works recommends; Sleek Options approves |
| Symbol onboarding (approval) | A | R | Dias.Works researches & configures; Sleek Options approves symbols |
| Production releases / deployments | I | R, A | Dias.Works owns deployments; Sleek Options notified |
| **Track 2 — Feature Development** | | | |
| Feature prioritization | R, A | C | Sleek Options owns backlog priority |
| Requirements clarification | R | C | Sleek Options provides requirements; Dias.Works clarifies |
| Estimation & sprint planning | C | R, A | Dias.Works estimates; Sleek Options validates |
| Design, development, testing | I | R, A | Dias.Works owns delivery |
| Feature acceptance | A | R | Dias.Works demos; Sleek Options accepts |
| Architecture decisions (F3 — infra) | A | R | Dias.Works recommends; Sleek Options decides |

**Legend:** R = Responsible (does the work), A = Accountable (owns the outcome), C = Consulted, I = Informed

---

### Escalation Process

#### Escalation Levels

| Level | Trigger | Escalated To | Response Expectation |
|-------|---------|-------------|---------------------|
| L1 — Operational | Issue within SLA; standard resolution path | Dias.Works team lead | Per SLA (P1: 1hr, P2: 4hrs, P3: TBD) |
| L2 — Domain | Issue requires business/domain decision or customer impact approval | Sleek Options KT lead / designee | Within 4 hours (business hours) |
| L3 — Management | SLA breach, resource conflict, scope disagreement, or unresolved L2 | Dias.Works project lead + Sleek Options stakeholder | Within 1 business day |
| L4 — Executive | Contractual dispute, major incident with business impact, engagement-level decisions | Dias.Works signatory + Sleek Options partner | As needed |

#### Escalation Flow

```
Issue Identified
      │
      ▼
L1: Dias.Works resolves within SLA
      │
      ├── Resolved → Close & document
      │
      ▼ (Unresolved / needs business decision)
L2: Escalate to Sleek Options domain contact
      │
      ├── Resolved → Close & document
      │
      ▼ (Unresolved / SLA at risk / scope conflict)
L3: Management escalation (both sides)
      │
      ├── Resolved → Close, document, update process
      │
      ▼ (Contractual / engagement-level)
L4: Executive escalation
```

#### Escalation Rules

- **P1 incidents:** Automatic L2 escalation if not resolved within 30 minutes. Automatic L3 if not resolved within 2 hours.
- **P2 incidents:** L2 escalation if domain input required. L3 if SLA breach imminent.
- **Track 2 blockers:** If sprint blocked for >1 day due to pending decision from Sleek Options, escalate to L2.
- **All escalations:** Documented in incident/issue tracker with timestamp, reason, and resolution.

---

### Communication Cadence

| Forum | Participants | Frequency | Purpose |
|-------|-------------|-----------|---------|
| Daily standup (during Phase 1 only) | Sleek Options KT lead + Dias.Works team | Daily | KT progress, blockers |
| Weekly sync | Sleek Options designee + Dias.Works lead | Weekly | Track 1 health, Track 2 progress, escalations |
| Sprint review | Sleek Options stakeholder + Dias.Works team | Per sprint (bi-weekly) | Demo, acceptance, retrospective |
| Monthly operational review | Sleek Options stakeholder + Dias.Works lead | Monthly | SLA performance, incident trends, capacity review, plan adjustments |

---

## 6. Risks & Mitigation

### Track 1 Risks

| # | Risk | Impact | Likelihood | Mitigation |
|---|------|--------|-----------|-----------|
| T1-R1 | KT sessions insufficient or rushed | Incomplete knowledge transfer; operational gaps post-handoff | Medium | KT documentation plan with sign-off criteria; shadow period before ownership transition |
| T1-R2 | Sleek Options KT resource unavailable/delayed | Phase 1 timeline extends; Track 2 start delayed | Medium | Agree KT schedule upfront; identify backup personnel at Sleek Options |
| T1-R3 | Existing backlog larger than expected | Track 1 ongoing effort exceeds 40% capacity; squeezes Track 2 | Medium | Backlog sizing during Phase 1; re-plan capacity split after actuals in Month 1 |
| T1-R4 | No existing SOPs or documentation | More effort required to create from scratch in Phase 2 | High | Gap analysis in Phase 1; scope Phase 2 effort accordingly |
| T1-R5 | Undocumented platform dependencies | Incidents during early maintenance due to unknown integrations | Medium | Comprehensive environment walkthrough; production shadow period; incident log review |
| T1-R6 | Track 1 ticket volume higher than estimated | Track 2 timelines slip; resource contention | Low–Medium | Buffer in estimates; monthly review of actuals vs. plan; escalate if sustained |

### Track 2 Risks

| # | Risk | Impact | Likelihood | Mitigation |
|---|------|--------|-----------|-----------|
| T2-R1 | Infrastructure migration complexity underestimated | Cost/timeline overrun on F3 | High | Discovery sprint before full commitment; phased migration; architecture decision record |
| T2-R2 | Legacy website has undocumented pages/dependencies | Website migration (F2) delays and scope creep | Medium | Content/dependency audit as first task in F2 sprint; decommission checklist |
| T2-R3 | Tradier API changes or rate limitations | F1 scope change or rework | Low | Early API exploration during KT phase; Tradier documentation review |
| T2-R4 | DB performance issues rooted in architecture (not just queries) | F4 scope expands beyond tuning into redesign | Medium | Profiling and root cause analysis first; scope gate before committing to structural changes |
| T2-R5 | Track 1 incidents interrupt sprint execution | Sprint commitments not met; velocity unpredictable | Medium | Track 1 priority acknowledged in sprint planning; sprint buffer (80% commitment); P1/P2 pause protocol |
| T2-R6 | Target hosting platform for F3 not decided in time | Sprint 8 blocked; idle capacity | Medium | Architecture decision required by end of Sprint 6; options shortlist prepared during KT |

---

## 7. Assumptions

- Track 1 ticket volume is low (to be validated with historical data and backlog sizing during Phase 1)
- Sleek Options will assign a dedicated KT resource as primary during Phase 1 and Phase 2
- Sleek Options provides timely access to systems, documentation, and personnel
- Infrastructure migration target platform is agreed upon before Sprint 8
- Existing production tickets will be handed over during Phase 1 for backlog creation
- Feature threshold (Track 1 minor enhancement vs. Track 2 feature) is agreed during Phase 2

---

## 8. Suggested Approach

1. **Month 1:** Complete Track 1 Phase 1 + 2. Sleek Options resource leads KT; Dias.Works shadows, documents, and builds the task backlog. No Track 2 work — focus entirely on knowledge absorption, documentation, and operational readiness.
2. **Month 2 onward:** Begin Track 2 sprints. Dias.Works is now primary on all work. Start with DB Performance (F4) as it's the quickest win and directly supports platform stability.
3. **Continuous:** Track 1 Phase 3 runs in parallel. Production tickets (from backlog and new) take priority; Track 2 work pauses if P1/P2 incidents arise.
4. **Monthly review:** Assess Track 1 actual load vs. estimate. Adjust Track 2 sprint capacity accordingly.

---

**Dias.Works**
