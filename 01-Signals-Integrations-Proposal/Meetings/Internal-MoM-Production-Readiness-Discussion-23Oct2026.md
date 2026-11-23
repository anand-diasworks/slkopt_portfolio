# Internal MoM — Production Readiness Discussion

**Project:** Signals Integration (Phase 1) — IBKR Integration (`#SignalsIntegration`)
**Type:** Internal discussion (Dias.Works) — **INTERNAL**
**Date:** 23 October 2026
**Attendees:** Anand (Lead), Prasanna (Coordinator), Dinesh Vemana (Developer)
**Tone:** Discussion-oriented working notes

> Internal working notes to align on production-readiness questions, unblock persistent delays, and agree the path to prod. Not client-facing.

---

## 1. Discussion Summary

### 1.1 IBKR Gateway handling in production (raised by Dinesh)
Dinesh raised how the **IBKR Gateway** should be handled in a production scenario — specifically the **frequency of restarts** needed to avoid stale connections while keeping continuous trading enabled. The team acknowledged the known caveat that gateway-based connectivity is **the only viable option** for IBKR here, so the restart/refresh strategy matters. Open points carried forward:
- Start/stop handling — manual (daily or weekly) vs automated restarts.
- Whether an automated restart approach is worth building for prod stability.

### 1.2 IP address instability (Dinesh's machine)
Dinesh's development access has been hampered by **IP address instability / frequent refresh**, which breaks Azure whitelisting and interrupts work. Update: **Anand has obtained IP whitelisting (save) permission in Azure**, which helps, but the underlying IP churn still needs a durable fix (see actions).

### 1.3 Persistent issues causing delays (Prasanna to drive resolution)
The team agreed Prasanna will drive resolution of the recurring blockers:

**A) IP address instability**
- Anand's Azure permission to save whitelisting — in place.
- IP refresh avoidance options discussed:
  - Avoid router restarts.
  - Configure **DDNS** on the router.
  - Buy a **static IP** from the ISP (~Rs 199/month).
  - An automation-based solution to re-whitelist on change.

**B) Time &amp; availability**
- **Dinesh's time** affected by power issues — mitigate with a **UPS install**.
- **Vardhan's time** — reduce dependency by **completing the KT and relieving him**.

### 1.4 Delays
- The project is already running **~1 week behind**.
- **Alert volume reality:** on recent test days only a small number of valid single-leg alerts appear (e.g. 1 valid alert), because **straddles are not processed in Phase 1**. This limits how much can be validated per day and feeds the case for adding straddles.

### 1.5 Current status &amp; path to production
**Completed:**
- Orders pipeline complete — Sleek alerts + IBKR integration + request/response with IBKR + persistence.

**To production:**
- 2–3 days of testing in Dev (issue/defect fixes).
- Test results so far are **good**.
- Then deploy to Prod.
- **Estimated time to prod: ~1 week.**

**What Phase 1 to prod delivers:**
- Primary alerts processing.
- Database persistence.
- Logging + error handling.

**Value framing:**
- Productionise **Primary trades only** first, and **stabilise**.
- Use the meantime to **add straddles** (in code, not production) and continue testing Primary.
- Proposal: **add straddles to the code now (not to production)**, then go with straddles after concrete testing.

---

## 2. Open Questions — Production Readiness

> To be resolved before / during prod cutover. Some need Sleek Options input.
### Chandu to answer below
#### Gateway 
- How to handle gateway **start and stop** — manual (daily or weekly) or automated restarts?
- What restart cadence avoids stale connections while keeping continuous trading enabled?

#### Straddles
- Can we **test straddles** (in dev / non-prod)?
- Is there **any impact** to the Primary flow from adding straddle handling?
- **Agreed direction:** go to prod with **Primary first**, add **straddles after concrete testing**.

#### Production Deployment
- What should be the **form of deployment artifacts**? (e.g. binaries / DLLs?)
- **Who performs the Prod deployment?**
- If **Dias.Works** performs the deployment, there is a dependency on **IP whitelisting** — which, as seen in Dev, may cause delays.

---

## 3. Decisions / Directional Agreements

| # | Decision (directional) |
|---|---|
| D1 | Productionise **Primary trades only** first; stabilise before adding more. |
| D2 | **Add straddles to the code now** (dev only, not production); promote to prod only after concrete testing. |
| D3 | Target **~1 week** to prod, after 2–3 days of Dev testing / fixes. |
| D4 | Prasanna to own resolution of the IP-instability and time/availability blockers. |

---

## 4. Action Items

| # | Action | Owner | Notes |
|---|--------|-------|-------|
| 1 | Resolve IP address instability — pursue DDNS on router / static IP from ISP (~Rs 199/mo) / automation; avoid router restarts | Anand (with Chandy) | Anand's Azure save-permission already in place |
| 2 | Install **UPS** for Dinesh to remove power-related downtime | Prasanna / Dinesh | Availability fix |
| 3 | Complete Scoring/KT to **relieve Vardhan** and reduce dependency | Prasanna / Dinesh / Prakhyat | Availability fix |
| 4 | Decide gateway start/stop strategy (manual vs automated restarts) and restart cadence | Anand / Chandu | Production-readiness open item |
| 5 | Add **straddle** handling to the code (dev only) and test; keep out of production until validated | Dinesh | Per D2 |
| 6 | Continue 2–3 days Dev testing of Primary; fix issues/defects - Linked delay of 1 day with Alerts not coming through | Dinesh | Pre-prod |
| 7 | Confirm **deployment artifact form** (binaries/DLLs) and **who deploys in Prod**; assess IP-whitelisting dependency for Prod if Dias.Works deploys | Anand / Prasanna (with Sleek Options) | May affect timeline |

---

## 5. Next Steps

- Finish Primary testing in Dev (2–3 days), then plan the Prod cutover (~1 week out).
- Progress straddle handling in parallel (code only) using the time freed by the Primary-first approach.
- Raise the production-deployment questions (artifact form, who deploys, IP whitelisting) with Sleek Options to avoid repeating the Dev-region delays.

---

*Dias.Works | Internal MoM — Production Readiness Discussion, 23 October 2026. INTERNAL working notes.*
