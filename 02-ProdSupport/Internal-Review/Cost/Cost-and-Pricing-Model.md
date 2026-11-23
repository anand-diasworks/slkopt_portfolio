# Cost & Pricing Model

**Project:** SleekOptions Platform Operations, Support & Maintenance  
**Client:** Sleek Options  
**Service Provider:** Dias.Works  
**Date:** 27 July 2026  
**Version:** 1.0 — Draft  
**Billing Frequency:** Monthly  
**Exchange Rate Reference:** ₹96 / USD (July 2026)

---

## 1. Rate Derivation

### Basis

| Parameter | Value |
|-----------|-------|
| Resource salary (annual) | ₹3.50L – ₹4.00L |
| Midpoint salary | ₹3.75L (₹31,250/month) |
| Working days/month | 22 |
| Working hours/month | 176 |
| Billable hours/month (75% utilization) | 132 |

### Cost Build-Up

| Component | Description | % of Rate |
|-----------|-------------|:---------:|
| Base salary | Resource compensation | 40% |
| Employer overheads | PF, insurance, compliance, tools, infra | 15–18% |
| Non-billable time | Admin, learning, coordination | 12–15% |
| Management overhead | Governance, reporting, QA | 8–10% |
| Profit margin | Net margin to Dias.Works | 20–30% |

---

## 2. Pricing Options

### Option 1 — Uniform Rate (2.5× multiplier, 20% profit)

Single rate applied across all tracks and phases.

| Parameter | Value |
|-----------|-------|
| Multiplier | 2.5× on salary |
| Profit margin | 20% |
| **Billing rate** | **₹650/hr (~$6.75/hr)** |

#### Cost Estimates — Option 1

**One-Time (Month 1)**

| Phase | Effort (Hours) | Rate (INR/hr) | Cost (INR) | Cost (USD) |
|-------|:--------------:|:-------------:|:----------:|:----------:|
| Phase 1: Handoff & KT | 80 | 650 | ₹52,000 | $540 |
| Phase 2: SOPs & Transition | 48 | 650 | ₹31,200 | $325 |
| **Total One-Time** | **128** | | **₹83,200** | **$865** |

**Monthly Recurring (Month 2 onward)**

| Component | Effort (Hours/Month) | Rate (INR/hr) | Cost/Month (INR) | Cost/Month (USD) |
|-----------|:--------------------:|:-------------:|:----------------:|:----------------:|
| Track 1 — Phase 3 (Maintenance) | 55 | 650 | ₹35,750 | $370 |
| Track 2 — Feature Development | 77 | 650 | ₹50,050 | $520 |
| **Total Monthly (full capacity)** | **132** | | **₹85,800** | **$895** |
| Track 1 only (maintenance months) | 55 | 650 | ₹35,750 | $370 |

**Annual Projection (Post-Transition)**

| Scenario | Annual Cost (INR) | Annual Cost (USD) |
|----------|:-----------------:|:-----------------:|
| Track 1 only | ₹4,29,000 | $4,470 |
| Track 1 + Track 2 (full capacity) | ₹10,29,600 | $10,725 |

---

### Option 2 — Blended Rate (2.5× Track 1 + 3.0× Track 2, 30% profit)

Single blended rate that accounts for higher complexity in feature development.

| Parameter | Value |
|-----------|-------|
| Track 1 multiplier | 2.5× |
| Track 2 multiplier | 3.0× |
| Blended multiplier (weighted @ 40:60 T1:T2) | 2.8× |
| Profit margin | 30% |
| **Billing rate** | **₹780/hr (~$8.15/hr)** |

#### Cost Estimates — Option 2

**One-Time (Month 1)**

| Phase | Effort (Hours) | Rate (INR/hr) | Cost (INR) | Cost (USD) |
|-------|:--------------:|:-------------:|:----------:|:----------:|
| Phase 1: Handoff & KT | 80 | 780 | ₹62,400 | $650 |
| Phase 2: SOPs & Transition | 48 | 780 | ₹37,440 | $390 |
| **Total One-Time** | **128** | | **₹99,840** | **$1,040** |

**Monthly Recurring (Month 2 onward)**

| Component | Effort (Hours/Month) | Rate (INR/hr) | Cost/Month (INR) | Cost/Month (USD) |
|-----------|:--------------------:|:-------------:|:----------------:|:----------------:|
| Track 1 — Phase 3 (Maintenance) | 55 | 780 | ₹42,900 | $445 |
| Track 2 — Feature Development | 77 | 780 | ₹60,060 | $625 |
| **Total Monthly (full capacity)** | **132** | | **₹1,02,960** | **$1,070** |
| Track 1 only (maintenance months) | 55 | 780 | ₹42,900 | $445 |

**Annual Projection (Post-Transition)**

| Scenario | Annual Cost (INR) | Annual Cost (USD) |
|----------|:-----------------:|:-----------------:|
| Track 1 only | ₹5,14,800 | $5,360 |
| Track 1 + Track 2 (full capacity) | ₹12,35,520 | $12,870 |

---

## 3. Options Comparison

| Parameter | Option 1 | Option 2 |
|-----------|:--------:|:--------:|
| Rate (INR/hr) | ₹650 | ₹780 |
| Rate (USD/hr) | $6.75 | $8.15 |
| Profit margin | 20% | 30% |
| One-time cost (INR) | ₹83,200 | ₹99,840 |
| Monthly full capacity (INR) | ₹85,800 | ₹1,02,960 |
| Annual (Track 1 only) | ₹4,29,000 | ₹5,14,800 |
| Annual (Track 1 + Track 2) | ₹10,29,600 | ₹12,35,520 |
| Positioning | Competitive / relationship-building | Sustainable / standard margin |

---

## 4. Effort Assumptions

### Phase 1: Handoff & KT — 80 hours

| # | Activity | Hours |
|---|----------|:-----:|
| 1.1 | Technology stack walkthrough | 8 |
| 1.2 | Business domain knowledge transfer | 16 |
| 1.3 | Codebase handover & architecture review | 16 |
| 1.4 | Environment access provisioning | 4 |
| 1.5 | Existing documentation review | 8 |
| 1.6 | Shadow period | 12 |
| 1.7 | KT documentation delivery | 12 |
| 1.8 | Task backlog creation | 4 |
| | **Total** | **80** |

### Phase 2: SOPs & Transition — 48 hours

| # | Activity | Hours |
|---|----------|:-----:|
| 2.1 | SOP creation | 16 |
| 2.2 | SLA formalization | 4 |
| 2.3 | Support channels & escalation matrix | 8 |
| 2.4 | Incident tracking & reporting setup | 8 |
| 2.5 | Governance structure definition | 4 |
| 2.6 | Operational ownership transition | 8 |
| | **Total** | **48** |

### Phase 3: Monthly Maintenance — 55 hours/month

| # | Activity Area | Hours/Month |
|---|--------------|:-----------:|
| 3.1 | Platform Monitoring & Incident Management | 10 |
| 3.2 | User Login & Authentication Support | 4 |
| 3.3 | Database Administration & Support | 6 |
| 3.4 | Subscription & Customer Account Management | 4 |
| 3.5 | Alerting System Operations | 6 |
| 3.6 | Tradier Integration Support | 4 |
| 3.7 | Payment Processing & Billing (Stripe) | 4 |
| 3.8 | Symbol Onboarding & Market Support | 4 |
| 3.9 | System Maintenance | 4 |
| 3.10 | Bug Fixes | 4 |
| 3.11 | Minor Enhancements | 3 |
| 3.12 | Documentation | 2 |
| | **Total** | **55** |

### Track 2: Feature Development — 77 hours/month (remaining capacity)

| # | Feature | Estimated Total Hours | Sprints (2-week) |
|---|---------|:---------------------:|:----------------:|
| F1 | Focus Symbol Signals via Tradier API | 120 | 2–3 |
| F2 | Legacy Website Migration & Decommission | 280 | 5–7 |
| F3 | Infrastructure Migration | 300 | 6–8 |
| F4 | DB Performance Optimization | 60 | 1–2 |
| | **Total** | **760** | **~14–20** |

*Note: Track 2 effort estimates are indicative. Final estimates to be confirmed post-KT.*

---

## 5. Billing Schedule

| Month | Components | Invoice (Option 1) | Invoice (Option 2) |
|-------|-----------|:------------------:|:------------------:|
| Month 1 | Phase 1 + Phase 2 (one-time) | ₹83,200 | ₹99,840 |
| Month 2+ | Phase 3 + Track 2 (full capacity) | ₹85,800/mo | ₹1,02,960/mo |
| Month 2+ | Phase 3 only (no Track 2 sprint) | ₹35,750/mo | ₹42,900/mo |

### Billing Terms

| Parameter | Detail |
|-----------|--------|
| Invoice frequency | Monthly |
| Payment terms | Net 15 days from invoice date |
| Currency | INR (primary) with USD equivalent noted |
| Exchange rate | ₹96/USD (fixed for contract period, or applied at invoicing) |
| Track 2 billing | Billed for completed sprint work; uncommitted sprints not billed |
| Effort variance | Exceeding estimates by >10% communicated and approved before billing |
| Taxes | All costs exclusive of GST / applicable taxes |

---

## 6. Rate Card (Client-Facing — Single Rate)

### Option 1

| Role | Rate (INR/hr) | Rate (USD/hr) |
|------|:-------------:|:-------------:|
| Development & Operations | ₹650 | $6.75 |

### Option 2

| Role | Rate (INR/hr) | Rate (USD/hr) |
|------|:-------------:|:-------------:|
| Development & Operations | ₹780 | $8.15 |

---

## 7. Notes

- All costs are exclusive of applicable taxes (GST / withholding tax).
- Track 2 effort estimates are indicative; final sizing post-KT.
- Monthly maintenance hours assume low ticket volume (~30–40% capacity). If volume exceeds estimate, revised monthly cost will be proposed.
- Rate card effective for initial engagement period (12 months); subject to annual review.
- Exchange rate: ₹96/USD reference (July 2026). To be fixed or floating by agreement.
- Effort hours are based on a single resource model. DevOps/Infra specialist (if needed for F3) will be quoted separately.

---

**Dias.Works**
