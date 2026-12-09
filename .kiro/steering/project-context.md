---
inclusion: always
---

# SleekOptions Workspace — Project Context

This workspace holds work for the client **Sleek Options**, organized into **separate project streams** plus shared account-level and branding context. The streams are commercially and technically independent: different scope, different proposals, different rates. Do not mix content, numbers, or documents across streams unless explicitly asked.

## Context Keywords

Prompts set context with a `#`-prefixed keyword. When a keyword is present, scope all work (files read, edits, numbers, documents) to that context only.

| Keyword | Context | Folder | Notes |
|---------|---------|--------|-------|
| `#Account` | Global account context | (workspace root) | Client = Sleek Options. Account-wide context shared by all projects. No project rates live here. |
| `#Assets` | Common branding | `Assets/` | Shared Dias.Works branding (logos, brand info) used by all projects. |
| `#SignalsIntegration` | Signals Integrations | `01-Signals-Integrations-Proposal/` | Standalone project. |
| `#ProdSupport` | Production Support & Maintenance | `02-ProdSupport/` | Proposal work-in-progress; engagement not started. |
| `#ScoringModel` | Scoring Model | `03-ScoringModel/` | Standalone project. Alert scoring ML model (+ AI confidence indicator). Each project folder holds `Meetings/` and `Requirements/`. |

**Folder naming:** project streams use numbered prefixes — `01-` Signals Integrations, `02-` Production Support, `03-` Scoring Model.

## Project Streams

### Signals Integrations — `#SignalsIntegration`
- **Location:** `01-Signals-Integrations-Proposal/` (includes `WorkingFiles/`, `Deliverables/`, meeting notes).
- **Status:** Standalone project — scoped and quoted independently.
- **Nature:** Data Sync Layer + IBKR (Interactive Brokers) integration — Phase 1.
- **Rates:** Defined within this project's own files. Do not source from any other stream.

### Production Support & Maintenance — `#ProdSupport`
- **Location:** `02-ProdSupport/` (formerly `Docs/`; includes `WorkingDocs/`, `Internal-Review/`).
- **Status:** Not started. Proposal is work-in-progress (WIP).
- **Nature:** Broader engagement covering the SleekOptions platform (support, maintenance, platform scope).
- **Rates:** Defined within this project's own files. Do not source from any other stream.

### Scoring Model — `#ScoringModel`
- **Location:** `03-ScoringModel/` (includes `Meetings/`, `Requirements/`).
- **Status:** Standalone project — knowledge transfer underway from Sleek Options (Vardhan) to Dias.Works. KT sessions numbered sequentially (KT-01, KT-02, …).
- **Nature:** Alert scoring ML model (profit-bucket score 0–5, random forest / Python) plus a proposed AI confidence indicator (Red/Orange/Green). Advisory signal — does not filter alerts or alter alert generation.
- **Rates:** Defined within this project's own files. Do not source from any other stream.

## Legal Entities & Signatories

Use these **legal entity names** on all sign-off / contractual documents (SoW, Pricing & Sign-Off, Formal Quotation). "Sleek Options" and "Dias.Works" remain acceptable as trading/brand names in prose and non-contractual context.

| Role | Legal entity name | Authorized signatory | Title |
|------|-------------------|----------------------|-------|
| Client | **SleekOptions Investment LLC** | Shekar Gupta Vinnakota Chandra (short: Chandu; email: shekar@sleekoptions.com) | Authorized Signatory |
| Service Provider | **DOTWEB IDEAS LLP** (reference name: Dias.Works) | Vinod Achanta | CEO & Founder (Authorized Signatory) |

## Rates & Commercials

Rates and commercial figures are **per individual project** and set within each project's own files and context. There is no account-level rate. Never copy commercial figures, scope, or pricing from one stream into another.

**Currency convention:** All pricing, quotes, and cost references are expressed in **USD only**. Do not introduce INR (or any other currency) figures or conversion-rate language into pricing/commercial documents. Engagements are settled in USD via international wire; as software exports, GST does not apply.

## Document Output Format

**Client-facing documents are delivered as PDF.** Author documents in branded HTML (per `Assets/Custom-branding-info.md`), then **generate a PDF** as the deliverable for anything shared with the client (e.g. minutes of meeting, scope, schedule, communication plan, pricing/sign-off, statement of work).
- Keep the HTML as the editable source; produce the PDF from it (A4, print-ready CSS, branded topbar/footer).
- PDF generation: headless Chrome/Edge `--print-to-pdf` (e.g. `chrome --headless --disable-gpu --no-pdf-header-footer --print-to-pdf="out.pdf" "file:///path/to/doc.html"`).
- **Internal-only documents** (marked "INTERNAL") may remain HTML/markdown and do not require a PDF unless requested.

## When No Context Keyword Is Given

If a prompt contains no context keyword and the target stream cannot be reliably inferred from the file paths referenced:
- **Ask the user which context the request targets, and show the available context keywords** (`#Account`, `#Assets`, `#SignalsIntegration`, `#ProdSupport`, `#ScoringModel`).
- Do not assume a stream or begin making changes until the context is confirmed.
