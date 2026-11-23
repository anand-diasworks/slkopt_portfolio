# SOW Feedback Response — Draft (Internal Review)

**Context:** Chandu (Sleek Options) reviewed the Statement of Work and raised the following questions.
**Status:** Internal draft — to be reviewed by Anand before responding to client.
**Date:** August 2026

---

## Base Approach (Fixed)

| Parameter | Value |
|-----------|-------|
| Billing rate | ₹625/hr |
| Monthly hours | 80 hrs |
| Monthly billing (excl. GST) | ₹50,000 |
| GST (18%) | ₹9,000 |
| Monthly invoice total | ₹59,000 |

This is the fixed base for the initial 6-month period. Rate revisions apply after 6 months.

---

## Client Questions & Responses

### Q1: When you say +20% on billing rate, does this include GST?

**Response:**

No. The rate revision applies to the base billing rate only. GST is a statutory obligation per Government of Telangana / India compliance and is always calculated separately and added on top of the base amount on every invoice.

**Current billing (Months 1–6):**

| Line Item | Amount |
|-----------|-------:|
| 80 hours × ₹625/hr | ₹50,000 |
| GST @ 18% | ₹9,000 |
| **Invoice Total** | **₹59,000** |

**After first revision (+20%, from Month 7):**

| Line Item | Amount |
|-----------|-------:|
| 80 hours × ₹750/hr | ₹60,000 |
| GST @ 18% (per Govt. of TG/India compliance) | ₹10,800 |
| **Invoice Total** | **₹70,800** |

GST is never included in the rate or rate revision — it is always a separate statutory line item per Govt. of TG/India compliance.

---

### Q2: When you say Standard Rate Revision, can you provide the actual rate?

**Response:**

Yes. Our standard rate is ₹780/hr. The ₹625/hr rate reflects a partnership pricing period for the first 6 months. From Month 7, the partnership rate period ends and the standard rate applies — however, even after this transition, your effective rate (₹750/hr) remains below our standard rate (₹780/hr) as a continued partnership consideration.

**Rate Progression Table:**

| Period | Basis | Effective Rate | Monthly (80 hrs, excl. GST) | GST (18%) | Invoice Total |
|--------|:-----:|:--------------:|:---------------------------:|:---------:|:-------------:|
| Months 1–6 (Partnership rate) | ₹780 − 20% | ₹625/hr | ₹50,000 | ₹9,000 | ₹59,000 |
| Months 7–12 (Partnership rate period ends) | Standard applies | ₹750/hr | ₹60,000 | ₹10,800 | ₹70,800 |
| Year 2 (SRR +15%) | ₹750 + 15% | ₹863/hr | ₹69,000 | ₹12,420 | ₹81,420 |
| Year 3 (SRR +15%) | ₹863 + 15% | ₹992/hr | ₹79,360 | ₹14,285 | ₹93,645 |

**Key points:**
- Months 1–6: Partnership rate of ₹625/hr (20% below standard)
- Month 7 onward: Partnership rate period ends; standard rate applies at ₹750/hr — still below our standard rate of ₹780/hr as a continued partnership consideration
- Year 2+: Standard Rate Revision (SRR) of +15% annually applies on the prevailing rate

**SOW update required:** Add this rate progression table to Section 6.2 in the revised SOW. Reframe "rate revision" as "partnership rate period" language.

---

### Q3: In Track 2, what is "Focus symbol signal to send via API to Tradier"? Can we replace that with "Alert scoring and filtering low score alerts"?

**Response:**

We agree that the feature description in the SOW should remain at a high level. The detailed definition — including alert scoring logic, filtering criteria, and Tradier delivery behavior — should be captured in the **feature backlog** as a proper work definition during sprint planning.

**Our suggestion for the SOW:**

Replace the current F1 description with a broader, accurate label that captures both Chandu's intent and the delivery mechanism:

| Current (SOW) | Suggested Replacement |
|---------------|----------------------|
| Focus symbol signals to send via API to Tradier | Alert scoring, filtering & qualified signal delivery to Tradier |

This covers:
- **Alert scoring** — evaluate and assign quality scores to alerts
- **Filtering** — suppress low-score alerts from delivery
- **Qualified signal delivery** — send only qualifying alerts to Tradier via API

The detailed acceptance criteria, scoring thresholds, and filtering rules will be defined in the sprint backlog when this feature is taken up for development.

**Recommendation:** Keep the SOW description concise (as above). A detailed feature definition document with acceptance criteria, scoring thresholds, and filtering rules will be created during the sprint planning session where F1 will be prioritized.

---

### Q4: Is the billing rate ₹600–₹650 after the 20% goodwill adjustment? Then mention the actual rate with 20% so they see the rate variation.

**Response:**

The adjusted billing rate is **₹625/hr**. This is the partnership rate for the initial 6-month period — a 20% consideration below our standard rate of ₹780/hr.

| | Amount |
|--|:------:|
| Standard billing rate | ₹780/hr |
| Partnership goodwill adjustment (~20%) | −₹155 |
| **Partnership rate (Months 1–6)** | **₹625/hr** |

From Month 7, the partnership rate period ends and the standard rate applies at ₹750/hr — which remains below our standard rate of ₹780/hr as a continued partnership consideration.

| Period | Rate | vs. Standard (₹780) |
|--------|:----:|:-------------------:|
| Months 1–6 | ₹625/hr | −20% (partnership rate) |
| Month 7–12 | ₹750/hr | −4% (continued partnership consideration) |
| Year 2+ | SRR applies | +15% on prevailing rate |

**SOW update required:** Section 6.1 to be updated with:
- Single rate: ₹625/hr (remove the ₹600–₹650 range)
- Show standard rate (₹780) and partnership adjustment for transparency
- Reframe as "partnership rate period" rather than "discount"

---

### Q5: Monthly budget is ₹50K–₹55K at 80 hrs, but the math doesn't add up.

**Response:**

Your observation is correct. With the adjusted rate of ₹625/hr, the calculation is straightforward:

| Parameter | Value |
|-----------|------:|
| Rate | ₹625/hr |
| Hours/month | 80 |
| Monthly billing (excl. GST) | **₹50,000** |
| GST @ 18% | ₹9,000 |
| Invoice total | ₹59,000 |

The earlier ₹50K–₹55K range in the SOW draft reflected the discussion range and will be worded to the fixed ₹50,000/month (excl. GST) in the revised SOW. The range is no longer applicable since we've considered at ₹625/hr × 80 hrs = ₹50,000.

---

## Summary of SOW Changes Required

| # | Section | Change |
|---|---------|--------|
| 1 | 6.1 Pricing | Fix rate at ₹625/hr (remove range). Show standard rate ₹780/hr with partnership adjustment = ₹625 |
| 2 | 6.1 Pricing | Fix monthly budget at ₹50,000 (remove ₹55K reference) |
| 3 | 6.1 Pricing | Reframe "discount" as "partnership rate period" |
| 4 | 6.2 Rate Revision | Replace "+20% revision" with "partnership rate period ends; standard rate (₹750) applies" |
| 5 | 6.2 Rate Revision | Add full rate progression table with invoice examples |
| 6 | 6.2 Rate Revision | Note: post-revision rate (₹750) remains below standard (₹780) as continued partnership consideration |
| 7 | 6.2 Rate Revision | Explicit note: "GST always calculated separately on prevailing rate" |
| 8 | 3.2 Track 2 (F1) | Update to: "Alert scoring, filtering & qualified signal delivery to Tradier" |
| 9 | 6.3 Billing | Add sample monthly invoice breakdown |

---

## Next Steps

1. Internal review of this response | Chandu
2. Finalize response and send to Chandu | Anand
3. Update SOW (v1.1) with agreed changes | Anand
4. Circulate revised SOW for final review/sign-off | Anand/Chandu

---
