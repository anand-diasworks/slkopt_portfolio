# Kickoff Meeting — Talking Points

**Project:** Signals Integration (`#SignalsIntegration`) — Data Sync Layer + IBKR Integration (Phase 1)
**Duration:** 1.5 hours
**Attendees (expected):** Chandu (Sleek Options / sponsor + SME), Dias Works team (PM, dev, delivery)
**Purpose:** Share IBKR research, walk through POC results, align on schedule & dependencies.

---

## Agenda & timing (90 min)

| # | Item | Time |
|---|------|------|
| 0 | Welcome & objectives | 5 min |
| 1 | IBKR research updates | 20 min |
| 2 | POC results walkthrough | 30 min |
| 3 | Schedule & dependencies | 30 min |
| 4 | Wrap-up, actions, next steps | 5 min |

> Keep 1 and 2 crisp so the bulk of discussion lands on item 3 (dependencies) — that's where decisions are needed.

---

## 0. Welcome & objectives (5 min)

- Thank the team; quick round of intros if needed.
- Frame the meeting: "We've done real research and a live proof-of-concept against IBKR. Today we share what we proved, and align on what we each need to start the build cleanly."
- Set the tone: **integration feasibility is proven; today is about readiness, not whether it can be done.**

---

## 1. IBKR Research Updates (20 min)

**Headline:** We chose an API, tested it live, and de-risked the hardest part before the build.

- **API selected:** IBKR **Client Portal Web API** (REST) via the local Client Portal Gateway — simplest path for the trading calls we need.


- **How order placement really works:** it's **not one call** — it's a short sequence: authenticate → resolve contract (`conid`) → submit order → (sometimes) confirm a reply/warning → check status. Good to set this expectation early.


- **Contract resolution nuance:** a symbol returns **multiple listings** (exchanges/currencies). We must select the right one (exchange + security type) — e.g. INFY returned both a NYSE ADR and an NSE listing.


- **Currency principle (important):** trade in the **account's funded currency** (USD account → USD instruments). IBKR does **not** auto-convert, and runtime FX conversion is a separate, permissioned capability — **Phase 1 assumes single-currency USD→USD.**


- **Auth evolution:** IBKR is consolidating toward OAuth 2.0; the Gateway session works today. We'll re-confirm the auth surface at build start.


*If asked "is it feasible?" → Yes. Proven live. See POC.*



---

## 2. POC Results Walkthrough (30 min)

**Headline:** Using only the data and access we have today, we proved the integration mechanics end-to-end.

### What we proved (live)
- **Authenticated session** to IBKR (paper account).
- **Contract resolution** for your actual alert instruments — SYF, HOOD, CCJ, ENPH.
- **Live market data** (last / bid / ask / volume) for those instruments.
- **Order submission accepted** — a same-currency (INR) order returned `Submitted` with an order id. The submit path works on a fundable instrument.
- **USD order rejection** captured cleanly — the request format was understood; rejected only for **insufficient USD funds** (a documented, parseable reason).

### Be precise (don't overclaim)
- The INR order was **accepted (Submitted)**, not confirmed **filled** — a real fill depends on market hours; fill-lifecycle confirmation is a Discovery item.
- The INR trade proves **mechanics only**, not the USD trading domain.
- No real money — **paper account**, simulated.

### What's blocked, and why it matters
- **USD happy-path fill and FX conversion are blocked** — the trial account is INR-funded, USD is negative, and Forex conversion is denied by account permission (not a code issue, not fixable by us).
- **This is the proof-of-need:** to validate real USD trades we need a **USD-funded, US-permissioned dev/test account** from Sleek Options.

### Two evidence runs to reference
- **31 Aug:** mechanics + USD rejection (Scenario 2) + FX block documented.
- **11 Sep:** live session, market data, and INR order accepted.

*Optional live demo:* if time and appetite — run auth + snapshot + INR order live (rehearsed). Otherwise show captured evidence.

---

## 3. Schedule & Dependencies (30 min) — the decision-heavy part

**Headline:** ~4 weeks development + 1 week go-live, all relative to **T** (sign-off/kickoff). The schedule only holds if the dependencies land on time.

### Shape of the plan (relative to T)
- **Week 1** — Discovery & Design (codebase walkthrough, SME deep-dive, confirm ingest schema, IBKR elaboration).
- **Weeks 2–3** — Build (DataMapper + IBKR API Client + Response Processing + Logging).
- **Week 4** — Testing (Scenarios 1–4 + end-to-end, against a USD-funded account).
- **Week 5** — Go-live (deployment + 3-day hypercare).

### The dependencies we need from Sleek Options (walk through each, get an owner + date)
| # | Pre-condition | Needed by |
|---|---------------|-----------|
| 1 | Read-only Git repo access + codebase walkthrough | T (Week 1 start) |
| 2 | SME deep-dive session(s) | Week 1 |
| 3 | Sample request/response JSON (Sleek Options API) | T (Week 1 start) |
| 4 | **Defined ingest alert schema** (semantic, versioned) | Week 1 (before design) |
| 5 | IBKR API docs + sandbox/paper access | Week 1 |
| 6 | **USD-funded / permissioned IBKR account** | Week 3 (before fill validation) |
| 7 | Azure environment access | Week 4 |
| 8 | Design-decision feedback | within 2 business days of request |

### The two hard dependencies to emphasize (from the research)
1. **Defined ingest alert schema (dep #4).** Our mapping analysis showed the sample alerts have gaps — missing quantity/side/order-type, a strike/right conflict, straddles and staged exits. Without a semantic schema, entry-alert auto-mapping confidence is ~55%; **with it, ~90%+.** This drives the DataMapper and is the #1 lever on quality and timeline.
2. **USD-funded/permissioned IBKR account (dep #6).** Proven by the POC — without it we cannot validate real fills or the full response scenarios. Needed for dev testing (Week 3) and again for production.

### Open design items to resolve in Discovery (name them, don't solve them now)
- DataMapper validation rules; full IBKR response codes; retry strategy; Scenario 4 (partial-failure) logic; straddle leg-failure handling; staged-exit quantity tracking.
- **Sizing / side / order-type policy** — business rules that live with Sleek Options.

### Schedule risk to state plainly
- **25–30% timeline variance** possible based on discovery findings; communicated before core build proceeds. **Fixed price is unaffected** — variance is timeline only.
- Delays in any dependency shift dependent milestones by the same amount.
- Ingest-schema ambiguity is the primary build risk; account provisioning delay is the primary testing risk.

---

## 4. Wrap-up & next steps (5 min)

- Recap: **feasibility proven; build-ready once dependencies land.**
- Confirm **T (kickoff/sign-off date)** or the path to it.
- Capture **owners + dates** for dependencies #1–#8 (especially #4 schema and #6 USD account).
- Schedule the **SME deep-dive** and **codebase walkthrough** for Week 1.
- Agree to circulate **MoM** with actions.

---

## Questions to put to the client (if not covered)
- Can you provide a **defined, versioned ingest schema** (authoritative option-right, side convention, price semantics, strike/expiry formats, straddle-leg & staged-exit representation)?
- Who provisions the **USD-funded IBKR dev/test account**, and by when?
- Where does **position sizing** come from, and what's the **side/order-type policy**?
- Your platform's **.NET version / target framework**? (confirms our build environment)
- Confirm **Azure access** path for deployment + logging.

## Watch-outs (things not to say)
- Don't say the INR order "traded/executed" — say **accepted (Submitted)**.
- Don't promise a USD fill works yet — it's **pending a provisioned account**.
- Don't commit exact calendar dates until **T** is fixed — keep it relative to T.
