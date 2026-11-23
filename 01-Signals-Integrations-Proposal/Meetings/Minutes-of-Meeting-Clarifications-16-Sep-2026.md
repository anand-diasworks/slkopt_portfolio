# Minutes of Meeting — Signals Integration Clarifications

**Project:** Signals Integration (`#SignalsIntegration`) — Data Sync Layer + IBKR Integration (Phase 1)
**Meeting:** Clarifications walkthrough — Sleek Options alerts & IBKR order payload
**Date:** 18-Sep-2026
**Attendees:** Anand (Dias Works — PM), Dinesh Vemana (Dias Works — Lead Developer), Prasanna (Dias Works — Coordinator), Bhargav Kandula (Sleek Options), Shimming He (Sleek Options — SME). Chandu (Sleek Options) — absent (travelling); owns schema & platform access.

> **Reference:** The detailed clarifications (questions, responses, decisions per field) are captured in the **clarification tracker spreadsheet — attached in email**. This MoM records the discussion summary and action items only.

---

## 1. Purpose

Walk through the open clarifications on (a) the Sleek Options alert structure and (b) the IBKR order payload, based on the POC learnings, to facilitate inputs for design.

---

## 2. Discussion Summary

- **POC context shared:** Dias Works walked through the IBKR probe work to date — connecting via the Client Portal Web API (gateway), placing BUY/SELL orders, and observing acceptance, confirmation, fill, and status behaviour — to frame the clarifications.

- **Alert structure (Sleek Options side):** Reviewed alert schema, quantity rules, option details, expiry, and time-in-force. Agreement reached on the interim rules to unblock design; the authoritative schema and sample dataset to follow. Key alert fields are available as discrete values (no free-text parsing required).

- **IBKR order payload:** Reviewed connectivity/authentication approach, contract identification, order side, order type, limit price sourcing, and P&L handling. Confirmed the Web API + OAuth direction, with third-party OAuth access to be requested for unattended production use.

- **Order type discussion:** Notable discussion on order-type selection for options — market orders are unsuitable due to wide spreads; a limit/marketable-limit scheme and IBKR's Relative (REL) order type were discussed as candidates, to be analyzed and recommended.

- **Architecture note:** Multi-account operation, per-account session handling, round-trip latency, and contract-ID caching were discussed as design considerations for scale.

- **Detailed decisions:** all field-level questions, responses, and interim decisions are recorded in the clarification tracker spreadsheet (attached in email).

---

## 3. Action Items

| # | Action | Owner | Notes |
|---|--------|-------|-------|
| 1 | Provide the authoritative alert schema | Chandu (Sleek Options) | On return from travel |
| 2 | Share interim sample alerts / dataset to build scenarios | Shimming (Sleek Options) | Until formal schema arrives |
| 3 | Share the Sleek Options developer's contact (email). Bhargav shared it: vardhan.performs@gmail.com | Bhargav (Sleek Options) | Developer available Sat (their time) / Sun morning (our time) | Complete |
| 4 | Provide Web API documentation (confirms production fields, incl. quantity) | Sleek Options (via Chandu) | — |
| 5 | Grant Sleek Options website (production) access to view alert fields | Chandu (Sleek Options) | For Dias Works |
| 6 | Analyze and recommend order-type policy (marketable-limit vs Relative, per entry/exit) | Bhargav | — |
| 7 | Design/Implement mapping per agreed interim rules (quantity, TIF, price, side, conID handling) | Dias Works (Dinesh) | Per tracker decisions |
| 8 | Pursue IBKR third-party OAuth access, SDK, demo & contact details. Sleek Options to own any licensing details | Dias Works (Anand) | Email sent to IBKR API Solutions; Sleek Options name approved |
| 9 | Provide IBKR account details / support for the IBKR request | Bhargav (Sleek Options) | Closed |
| 10 | Design async, one-session-per-account architecture (latency, caching, Azure scale) | Dias Works | Design phase |
| 11 | Post any field-level questions to the developer; track via email (vardhan.performs@gmail.com), copy Chandu | Dias Works (Anand) | — |

---

## 4. Next Steps / Cadence

- **Developer availability:** Saturday (their time) / Sunday morning (our time) — questions to be posted async in the interim.
- **Follow-up meeting:** planned around Saturday night (CT time) / Sunday, to include Vardhan/Bhargav (Shimming not required); Dias Works to circulate a note of questions beforehand. Dias Works will confirm if meeting is required, else track through email.
- **IBKR:** await API Solutions response; Sleek Options to assist if needed.

---

*Detailed clarifications and per-field decisions: see the clarification tracker spreadsheet (attached in email). Prepared by Dias Works. "Dias Works" and "DWI Agency" are trading names referring to the legal entity Dotweb Ideas LLP.*
