# NDA Comparison & Impact Analysis — Original (v01) vs Bhargav's Revision

**Prepared by:** Dias.Works (internal analysis)
**Parties:** Client = **SleekOptions Investment LLC** · Provider = **DOTWEB IDEAS LLP** (trading as Dias.Works)
**Documents compared:**
- **Original (v01):** `Non-Disclosure-Agreement-DiasWorks-SleekOptions-v01.pdf` (authored by Dias.Works, 14 Oct 2026)
- **Revised:** `SleekOptions_Texas_NDA_Limited_Code_Access_RevisedBhargav.pdf` ("Texas Client Draft — Draft for Legal Review", authored by SleekOptions)

> **How this was produced:** The original text was read from the project copy (`Project-Logistics/NDA.txt`). The revised PDF's text was extracted from the file directly (it is a ReportLab/compressed PDF, so the raw bytes are not human-readable). Clause references below are to the revised draft's own numbering.
>
> ⚠️ **Not legal advice.** This is a commercial/operational review to brief Dias.Works before counsel review. Several revised clauses are legally significant and should be read by a lawyer before signing.

---

## 1. Headline: this is a full rewrite, not a markup

Bhargav did not redline the Dias.Works draft — he **replaced it** with a client-favourable, Texas-law NDA (4 pages, 12 sections, "Draft for Legal Review"). It is materially **more protective of SleekOptions** and **more onerous on the Provider (Dias.Works)** than our v01. The structure, governing law, IP mechanism, security bar, and liability profile all changed.

**Bottom line for Dias.Works:** the revision is **worth pushback on several points** — chiefly governing law/jurisdiction (India → Texas), the new **indemnity**, the **24-hour breach-notice**, the **IP assignment-on-creation** (vs our payment-gated transfer), and the weaker **Background IP** protection. None are unusual for a client paper, but together they shift risk heavily onto us.

---

## 2. Main summary points of the NDA (what both versions do)

Both versions are a one-way NDA + limited code-access agreement letting Dias.Works access, test, and integrate SleekOptions' code for three projects: **Signal Integrations, Scoring Model Integration, and Production Support & Operations Maintenance.** Both cover: definition of Confidential Information, confidentiality obligations, limited code-access rights, IP ownership, security, return/destruction, term, limitation of use, governing law, and entire-agreement.

The revision keeps that spine but adds: SOW-gating of all work, a much higher security/incident bar, present-assignment of IP, indemnity, injunctive relief, and Texas jurisdiction.

---

## 3. Clause-by-clause differences

| Topic | Original (v01) — Dias.Works draft | Revised — Bhargav / SleekOptions | Impact on Dias.Works |
|-------|-----------------------------------|----------------------------------|----------------------|
| **Framing / tone** | Neutral mutual NDA | "Texas Client Draft", explicitly "to protect SleekOptions"; bracketed notices for counsel | Client-paper posture; expect client-favourable defaults throughout |
| **Effective date** | Fixed **14 Oct 2026** | Date of **last signature** ("Effective Date") | Minor/neutral |
| **Work-gating** | Use limited to the 3 named projects (Clause 10) | **Every access/change must sit under a signed SOW or written change approval** (§1.2) | Process overhead — need an SOW/approval in place before touching anything; no "just start" |
| **Confidential Information** | List incl. code, APIs, docs, business info (§2) | Much broader — adds **models, algorithms, scoring logic, signals, strategies, credentials, customer/account/transaction data, and "existence and terms of the Projects"** (§2.1) + standard carve-outs (§2.2) + compelled-disclosure process (§2.3) | Broader duty, but the **carve-outs (public/known/independently developed) are new and favour us** — worth keeping |
| **AI/ML restriction** | — none — | **Cannot use Client code/data/outputs to train/fine-tune/evaluate any ML/AI model, or submit to public/third-party GenAI, without written approval** (§3.2) | **Direct operational constraint.** Our use of AI-assisted dev tooling (e.g. coding copilots) on Client code may be restricted. **Flag and clarify** — this needs an explicit carve-out or approved-tools list |
| **Reverse-engineering / benchmarking / publicity** | No reverse engineer/sublicense/redistribute; keep notices (§4) | Same + **no benchmarking, no publicity, no competing/derivative products** (§3.3) | We likely **cannot name SleekOptions as a reference/case study** without consent. Minor, but note for marketing |
| **Access & change control** | Deploy/change code & DB in Provider and Client environments where permissions granted (§4) | **Named accounts, least-privilege, Client-approved auth; no shared creds; no personal devices/unapproved repos; dev/test with synthetic/masked data; production changes need a written change ticket (approver, window, test results, backup, rollback); keep & hand over access logs** (§4.2–4.4) | **Significant operational burden.** Directly relevant to the current Dev-vs-Prod/paper-trading work. Workable but requires disciplined change management and logging |
| **Security bar** | "reasonable… safeguards" (§6) | **Written infosec program; MFA; encryption in transit & at rest; endpoint protection; patching; access reviews; credential rotation** (§5.1) | Raises the compliance bar to a defined checklist. Achievable but must be genuinely met |
| **Breach / incident notice** | — none — | **Written notice within 24 hours of any actual/suspected incident; preserve evidence; cooperate; no notifying anyone without Client approval** (§5.2) | **24h is tight.** Creates a hard obligation + potential indemnity exposure if missed. **Worth pushback → "without undue delay, max 48–72h"** |
| **Live data** | — none — | **No live personal/financial/brokerage/auth/transaction data in Provider environment without written approval; DPA required if processing personal data** (§5.3) | Reinforces the paper-trading/masked-data approach we already follow; note the DPA pre-condition |
| **IP ownership** | Client owns Client code + deliverables; **transfer takes effect on final payment** (§5.1) | **Present assignment — Provider "hereby irrevocably assigns upon creation" all Project Work to Client; fees are the consideration; must get written assignments from staff/subcontractors** (§6.2) | **Key change.** We lose the **payment-gated transfer** leverage. Under the revision, IP vests in Client **on creation, not on payment.** **Worth pushback → reinstate "assignment effective on final payment" or a licence-back until paid** |
| **Provider Background IP** | Retained; Client gets non-exclusive, perpetual, royalty-free licence **only to the extent embedded** (§5.2) | Retained **but** must be **identified before inclusion**; licence to Client is far broader — **perpetual, irrevocable, worldwide, fully paid, transferable, AND sublicensable, incl. right to modify/distribute/"have made"** (§6.3) | **Erodes our Background IP value.** Sublicensable + transferable + modify/distribute is close to a giveaway of our reusable tooling. **Worth pushback → narrow to internal use, non-sublicensable** |
| **Open-source / malicious code** | — none — | **No copyleft/attribution-burdened OSS without approval + inventory; no malicious code/backdoors/undisclosed telemetry** (§6.4) | Reasonable; just requires an OSS inventory discipline |
| **Personnel / subcontractors** | Restrict to need-to-know, bound by equal obligations (§3) | **Only SOW-named/approved personnel; prior written approval for any subcontractor; remove access on request & confirm in writing** (§7) | Means Dinesh/others must be **named in the SOW**; subcontracting needs sign-off. Ties to current access-request work |
| **Term** | 3 years; confidentiality survives **3 years** post-termination (§8) | 3 years, **either party may terminate on 30 days' notice; Client may terminate immediately on breach**; confidentiality survives **5 years**, and **indefinitely for trade secrets/source/credentials** (§8) | Longer tail; easier Client exit. The indefinite tail for source/credentials is standard but note it |
| **Return / destruction** | On request/termination: backup & return **or** destroy + certify (§7) | **Within 10 days**; return **or** destroy at Client's direction; narrow **law/backup retention** carve-out, deleted within **90 days** (§9) | Tighter timing; the backup carve-out actually **helps us** operationally |
| **Representations & indemnity** | — none — | **Provider defends/indemnifies Client (and affiliates/officers) for third-party claims from Provider breach, legal violations, or IP infringement by Provider's work/Background Materials** (§10.1–10.2) | **Most significant new risk.** Uncapped indemnity + no liability cap anywhere. **Strong pushback → add a liability cap (e.g. fees paid), mutual carve-outs, exclude indirect/consequential damages** |
| **Injunctive relief** | — none — | Client may seek **injunctive/equitable relief**; no remedy exclusive (§10.3) | Standard for NDAs; acceptable |
| **Governing law** | **India; courts at Hyderabad, Telangana** (§11) | **State of Texas; exclusive venue Harris County / S.D. Texas, Houston** (§11) | **Major change.** Disputes move to Texas — costly/impractical for an India-based LLP. **Worth pushback → neutral forum or India; at minimum understand cost of Texas litigation** |
| **Conflict / precedence** | Entire agreement (§12) | **This Agreement controls over any SOW** for confidentiality, security, access, data, and IP unless SOW expressly overrides (§12.1) | NDA trumps SOW on the key risk areas — reduces our ability to soften terms later via an SOW |
| **Assignment** | — none — | **Provider cannot assign without consent; Client may assign to affiliate/successor** (§12.2) | One-sided but common |
| **Signatories** | Vinod Achanta (CEO, DOTWEB IDEAS LLP) / Shekar Gupta Vinnakota Chandra | Same names; adds addresses + bracketed legal-notice emails to complete | Consistent with our legal-entity convention |

---

## 4. Likely reason / context for the revision

- **Client ran it through (or is routing it to) US counsel.** The revised draft is explicitly a **"Texas Client Draft — Draft for Legal Review"** authored under **SleekOptions Investment LLC**. SleekOptions is a Texas (Cypress, TX) entity, so their lawyer naturally re-based the agreement on **Texas law and Houston/Harris County venue** and rewrote it as a **client-protective paper**.
- **The engagement is touching sensitive, regulated territory** — live brokerage/trading integrations (IBKR), customer account/transaction data, and proprietary scoring/signal logic. That explains the beefed-up **Confidential Information definition, security program, 24-hour incident notice, live-data/DPA clause, and AI/ML training restriction** (protecting their algorithms from leaking into third-party AI tools).
- **IP certainty.** The move from *transfer-on-payment* to *assignment-on-creation* is a lawyer's instinct to remove any ambiguity about who owns deliverables — the client wants unconditional ownership of Project Work.
- **Vendor-risk hygiene.** The indemnity, named-personnel/subcontractor approval, change-control, and access-logging reflect standard enterprise vendor-security expectations, likely prompted by the production-access discussions (the current Dev→Prod paper-trading move).

In short: **nothing here reads as adversarial — it reads as "our lawyer standardised it on our home turf."** But standard client paper still shifts real risk to us.

---

## 5. Impact on Dias.Works — summary

**Operationally workable, legally heavier.** We can meet the security/change-control/named-personnel requirements with disciplined process (and they align with the Dev-vs-Prod work already underway). The legal/commercial shifts are what matter:

**Accept (reasonable / even helpful):**
- CI carve-outs (§2.2) and compelled-disclosure process (§2.3) — these *help* us.
- Security program (§5.1), OSS inventory (§6.4), named personnel (§7), return/destruction with backup carve-out (§9).
- Injunctive relief (§10.3), assignment (§12.2), general terms (§12).

**Push back (material risk):**
1. **Indemnity + no liability cap (§10.2).** Add a **cap (e.g. total fees paid)**, exclude **indirect/consequential** damages, and make IP indemnity subject to the usual carve-outs. *Highest priority.*
2. **Governing law / venue → Texas (§11).** Seek a **neutral forum** or India; failing that, price in the cost/impracticality of Texas litigation for an India LLP.
3. **IP assignment on creation (§6.2).** Reinstate **transfer on final payment** (our v01 position) or a **licence-back until paid**, to preserve payment leverage.
4. **Background IP licence too broad (§6.3).** Remove **sublicensable/transferable** and the right to **modify/distribute/"have made"**; limit to Client's internal use of the deliverable.
5. **24-hour incident notice (§5.2).** Soften to **"without undue delay, and no later than 48–72 hours."**
6. **AI/ML training restriction (§3.2).** Clarify an **approved-tools carve-out** so routine AI-assisted development isn't an inadvertent breach.

**Note (not blocking):** SOW-gating (§1) and NDA-over-SOW precedence (§12.1) mean we should ensure each project's SOW names the right people/systems and that commercial terms we care about are either in the NDA or expressly override it.

---

## 6. Recommended next step

Send a short, friendly counter-markup to Chandu/Bhargav accepting the structure and most clauses, and requesting the six pushback items above (lead with the **liability cap** and **governing law**). Have Dias.Works counsel (and, given Texas law, ideally someone comfortable with US contract terms) review §6 (IP), §10 (indemnity), and §11 (jurisdiction) before signature.

---

*Prepared by Dias.Works for internal briefing. Based on the original v01 text and the extracted text of Bhargav's revised PDF. Clause numbers refer to the revised draft. Not a substitute for legal advice.*
