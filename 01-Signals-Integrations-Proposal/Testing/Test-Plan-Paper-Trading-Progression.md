<!--  --># Test Plan — Paper Trading Progression (In-House → Real Customer → Production)

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Prepared by:** Dias.Works
**As of:** 29 October 2026
**Status:** Dev-server integration deployed; in-house paper-trading testing in progress (~4 days); high-severity defects fixed. **Production move approved on 28-Oct-2026** (in response to the 26-Oct webhook-reader contention). **Further testing with a real customer's paper trading account will run on Production, not Dev** — orders will reflect in the customer's IBKR Portal (virtual money).

> **Purpose:** Define the test cycles to move safely from in-house paper testing to a real customer's paper account **on Production**, with dependencies, risks/mitigations, performance measurement criteria, and a clear Production Go checklist. **No real money is involved in any cycle in this plan** — all accounts are IBKR paper (virtual money); the only change is that the customer-paper cycle now executes in the Production environment so orders appear in the customer's real IBKR Portal.

---

## 1. Current state

- Integration pipeline (webhook reader → alert→IBKR mapping → IBKR Client Portal Gateway in Docker) **deployed on the Dev server**, with in-house paper testing ongoing.
- Testing in progress against the **in-house IBKR paper trading account** (`DUR292360`) for ~4 days.
- **High-severity defects fixed** (contract-fidelity, duplicate order id, options-permission handling observed, etc.).
- **Production move approved 28-Oct-2026.** The decision was taken in response to the 26-Oct Dev-vs-Prod webhook-reader contention (STX-missing issue): running on Production removes the dual-reader ambiguity and lets the real customer-paper cycle execute where it will ultimately live. **The Progressive Test (Cycle B) therefore runs on Production**, so a real customer's paper orders appear in their IBKR Portal.
- **Dev testing is being turned off in favour of Production.** With only the Production reader active, the webhook-reader contention (R1) is **void** — there is no dual-reader path. This single-environment approach also lowers the reconciliation-ambiguity (R8) and multi-account leakage (R4) exposures for the current cycle (see §5).
- Known open items from prior cycles: RCA-001 (exact-expiry contract match) verification; RCA-003 (exit mis-classified as entry — fix applied 27-Oct, observation WIP); options-permission on the paper account.

---

## 2. Testing strategy — two parallel cycles

Two cycles run with overlap, not strictly one-after-the-other: the **in-house cycle continues as the regression/safety net (on Dev)** while the **progressive cycle** runs a real customer's paper account **on Production**.

| | **Cycle A — Ongoing Test (In-House Paper, Dev)** | **Cycle B — Progressive Test (Real Customer Paper, Production)** |
|---|---|---|
| **Environment** | Dev server | **Production** (approved 28-Oct-2026) |
| **Account** | Dias.Works / SleekOptions in-house paper account (`DUR292360`) | A real customer's **IBKR paper** account (virtual money), with consent |
| **Where orders appear** | In-house paper account | **The customer's own IBKR Portal** (paper/virtual money) |
| **Purpose** | Continuous regression + defect fixing + baseline metrics | Validate against real customer configuration, credentials, symbols, alert mix on Production |
| **Owner** | Dias.Works (Dinesh) + SleekOptions (Vardhan logs) | Joint; SleekOptions coordinates the customer |
| **Cadence** | Every market day, ongoing | Gated — starts only after Cycle A exit criteria met |
| **Data** | Live alerts (prod DB, read-only), paper execution | Same alert source, customer-scoped routing on Production, paper execution |

---

## 3. Recommended test cycles

### Cycle A — Ongoing Test (In-House Paper Trading Account)

**Goal:** Keep a continuously green baseline, catch regressions, and produce the metrics that gate Cycle B and Production.

| Phase | Focus | Duration (indicative) | Exit criteria |
|-------|-------|-----------------------|---------------|
| A1 — Stabilisation (current) | Fix high defects; confirm end-to-end on single-leg + straddle, entry + staged exits | In progress (~4 days done) | No open **High** defects; a full trading day with 0 critical failures |
| A2 — Regression baseline | Daily run; capture per-alert outcome (SUCCESS / FAILED / NOT_EXECUTED / SKIPPED); reconcile vs SleekOptions portal | 3–5 trading days | ≥ 2 consecutive clean days meeting the §6 metrics; daily report generated |
| A3 — Edge & recovery | Market-closed orders + reconcile; duplicate-alert idempotency; contract-unavailable handling; session re-auth; gateway restart | 2–3 trading days | All edge scenarios behave as designed and are logged |
| A4 — Ongoing regression (steady state) | Runs for the life of the engagement as the safety net behind Cycle B and prod | Continuous | Stays green; any regression pauses Cycle B |

### Cycle B — Progressive Test (Real Customer Paper Trade Account, on Production)

**Goal:** Prove the pipeline works for a real customer's account on Production — their credentials, their session/gateway, their alert mix — with orders appearing in **the customer's own IBKR Portal** and **without real-money exposure** (paper/virtual money).

| Phase | Focus | Duration (indicative) | Exit criteria |
|-------|-------|-----------------------|---------------|
| B0 — Pre-conditions (gate) | **Production deployment** of the integration verified healthy; customer **consent** in writing; customer paper account provisioned; account→gateway/session mapping configured on Prod; **single webhook-reader path confirmed on Production** | Before any trade | Prod pipeline healthy; all §4 dependencies met; sign-off to start |
| B1 — Dry run (no execution) | Route the customer's alerts through mapping on Prod with **execution disabled / shadow mode**; compare intended orders vs the customer's portal alerts; no orders placed | 1–2 trading days | Intended orders match the customer's portal alerts; 0 mis-maps |
| B2 — Single-account live paper (1 customer) | Enable execution on the **one** real customer paper account on Production; **orders now appear in the customer's IBKR Portal**; monitor every alert; daily reconciliation | 3–5 trading days | Meets §6 metrics on the customer account for ≥ 2 consecutive clean days; customer-portal orders reconcile |
| B3 — Soak / scale readiness | Sustained Production run; validate session stability, re-auth, reconciliation, and (if trialled) a **second** account to prove isolation | 3–5 trading days | Stable; no cross-account leakage; metrics hold |

> **Overlap:** Cycle A (Dev) keeps running as the regression safety net through B1–B3. If Cycle A regresses, **pause Cycle B** until the baseline is green again.
>
> **Note on orders visibility:** Because Cycle B runs on Production against the customer's paper account, placed orders are **visible in the customer's IBKR Portal** (Orders/Trades). This is expected and is the point of the cycle — it is still paper/virtual money, not real funds.

---

## 4. Dependencies

**Access & environment**
- NDA signed / provisional access confirmed (gates repo + dev-server + **production** + customer-account access).
- **Production environment access** for the integration (approved 28-Oct-2026) — deploy + operate the pipeline on Prod.
- Dev server available for Cycle A; Docker + IBKR Client Portal Gateway running and auto-login healthy in **both** Dev and Production.
- **Single webhook-reader path on Production** — exactly one reader consumes each alert (the Production move removes the Dev-vs-Prod dual-reader ambiguity seen on 26-Oct).
- Prod DB read access for alerts (read-only) continues to function.

**Customer-specific (Cycle B)**
- **Written customer consent** to use their paper account for testing.
- Customer **IBKR paper account** provisioned and funded with virtual money.
- **Options trading permission** enabled on the paper account (otherwise the utility falls back to STOCK mode — a known constraint).
- `gateway_sessions` mapping configured for the customer `accountId` → gateway URL/session.
- Customer's **symbol allow-list, algo-type, and quantity rule (3/1/1/1)** confirmed and loaded in config.

**People & process**
- Dinesh (integration/execution), Vardhan (logs investigation), SleekOptions (Chandu/Bhargav) for customer coordination and business sign-off.
- Daily reconciliation owner and a shared log/evidence location.
- Agreed defect-severity definitions and a go/no-go checkpoint between cycles.

**Tooling**
- Daily test report + alert-log→CSV conversion (`Convert-AlertLog-ToCsv.ps1`) for reconciliation evidence.

### 4.1 Data handling & DPA posture (developer vs client)

**Current practice (confirmed):** All logs and working data reside in **Production** and are **accessed only via the VM** — **no local downloads** to developer machines, and any working data is **discarded after use** (not persisted locally). Testing is on a **paper account (virtual money)**.

**Recommended best option for the developer-vs-client DPA:**

| Aspect | Recommended posture | Why |
|--------|---------------------|-----|
| Processing boundary | **Data stays in the client's Production/VM**; Dias.Works processes in-place and does not export | Keeps the client as the sole data custodian; minimises Dias.Works' processing footprint |
| Role | Dias.Works acts as a **data processor** acting only on client (controller) instructions, scoped to the Projects | Matches NDA §5.3 (DPA required if personal data is processed) |
| Access | **Named-account, least-privilege, VM-only**; no local copies, no personal devices, no unapproved repos | Aligns with NDA §4.2 / §5.1; supports audit |
| Data class in test | **Paper/virtual only** — no live personal, financial, brokerage, auth, or transaction data without written approval | NDA §5.3 pre-condition |
| DPA trigger | If **any personal data** is in scope (e.g. a real customer's identifying account data), sign a **lightweight DPA** before that cycle | NDA §5.3 explicitly requires a data-processing addendum |
| Logs/retention | Logs remain in Production; Dias.Works retains **no copies**; reconciliation evidence stays on the VM/shared location | Supports return/destruction (NDA §9) with nothing to return on the Dias.Works side |

**Net recommendation:** Because the current model is **VM-only, no-local-download, discard-after-use on a paper account**, a **full DPA is not strictly triggered yet** (no personal data leaves the client's control). The clean option is to **formalise this as a one-paragraph data-handling statement now** (processor role, VM-only, no local copies), and **sign a short DPA only if/when a real customer's personal data comes into scope** — which is also what NDA §5.3 requires. This keeps the developer unblocked while giving the client the processor assurances it needs.

---

## 5. Risks & mitigations

| # | Risk | Likelihood | Impact | Mitigation |
|---|------|-----------|--------|------------|
| R1 | ~~**Webhook-reader contention** (Dev vs Prod) causes a customer alert to be missed (as in STX 26-Oct)~~ | — | — | **VOID / Closed.** Dev testing is being turned **off** in favour of Production (approved 28-Oct). With only the Production reader running, there is **no dual-reader contention** — the risk no longer applies. Retained here as a record; superseded by the single-environment approach. |
| R2 | **Real customer account** mis-configuration (wrong symbols/qty/permissions) places unintended paper orders **visible in the customer's IBKR Portal** | Medium | Medium | B1 dry-run/shadow mode first; confirm customer config; paper-only (no real money). Customer is informed that paper orders will appear in their Portal |
| R10 | **Production operating on a customer-visible account** — a bug now shows in the customer's IBKR Portal, affecting confidence | Medium | Medium | Shadow-mode B1 before any execution; stop-trading switch; daily reconciliation + prompt comms to the customer on any anomaly |
| R3 | **Options permission** off on customer paper account → falls back to STK, not representative | Medium | Medium | Confirm permission in B0; if unavailable, document STK-mode scope and flag to client |
| R4 | **Cross-account leakage** when more than one account is active (sessions/credentials) | Low | High | **Lower exposure under the R1 approach** — testing is **single-account on Production** for now (multi-account deferred per 26-Oct MoM); with one active account there is no cross-account path during the current cycle. Keep the mitigation as a **design gate for when multi-account is enabled**: per-account session mapping, isolation test, never share credentials, least-privilege. Re-rate when a second account/gateway is introduced |
| R5 | **Session expiry / gateway restart** mid-session drops orders | Medium | Medium | Auto re-auth (~30-min check); reconcile endpoint picks up market-closed/again; restart runbook |
| R6 | **Customer data handling** (account data in a provider environment) | Low | Medium | **Clarified:** all logs live in **Production and are accessed via the VM** — **no local downloads**, and working data is **discarded after use** (nothing persisted on developer machines). Paper account only (virtual money). See §4.1 for the recommended developer-vs-client DPA posture |
| R7 | **Regression** from ongoing defect fixes breaks a previously-passing scenario | Medium | Medium | Cycle A regression runs daily; pause Cycle B on any regression; change log |
| R8 | **Reconciliation ambiguity** — "missing" trade is actually a reader/config artifact, costing investigation time | Low | Low | **Reduced under the R1 approach** — with a single Production reader and one log location (VM), the main source of ambiguity (Dev-vs-Prod dual readers) is removed. Residual low risk handled by the daily automated reconciliation report against the SleekOptions and customer IBKR portals |
| R9 | **Scope creep to real money** before readiness | Low | High | This plan is paper-only; real-money is a separate decision after Production Go criteria + client sign-off |

---

## 6. Test performance measurement criteria

Measured per trading day from the alert logs + IBKR portal + SleekOptions portal reconciliation.

| Metric | Definition | Target |
|--------|------------|--------|
| **Alert capture rate** | Alerts received by the integration ÷ alerts shown on SleekOptions portal (for in-scope symbols) | **100%** (no missed alerts; R1) |
| **Mapping accuracy** | Orders whose symbol/side/right/strike/expiry/qty match the intended alert ÷ total mapped | **100%** on in-scope alerts |
| **Execution success rate** | SUCCESS (order placed/filled) ÷ (total eligible, excluding legitimate NOT_EXECUTED / SKIPPED) | **≥ 98%** |
| **Legitimate-skip correctness** | SKIPPED/NOT_EXECUTED cases that are *correctly* skipped (e.g. <$5 guard, straddle-disabled, no prior entry, contract unavailable) | **100%** correctly classified |
| **Reconciliation match** | Integration outcomes that reconcile cleanly with the SleekOptions portal + IBKR portal | **100%** reconciled daily |
| **Order latency** | Alert received → order submitted to IBKR | **≤ 60s** typical (record p50/p95) |
| **Idempotency** | Duplicate/re-sent alerts that do **not** create duplicate orders | **100%** |
| **Session availability** | Gateway authenticated/connected during market hours | **≥ 99%**; auto re-auth on drop |
| **Defect counts** | Open High / Medium / Low at end of day | **0 High**, trending Medium→0 |
| **Clean-day streak** | Consecutive trading days meeting all above | **≥ 2** to pass a phase; **≥ 3–5** for Production Go |

---

## 7. Criteria for Production Go (sign-off to trade real customer paper on Prod)

The Production **environment move** was approved on **28-Oct-2026**. This section is the **go/no-go to enable live execution on a real customer's paper account on Production** (Cycle B2 onward) — still virtual money. All of the following must hold:

**Quality gates**
- [ ] **0 open High-severity defects**; no open Medium defects that affect order correctness.
- [ ] **≥ 3–5 consecutive clean trading days** meeting all §6 metrics — across **both** Cycle A (in-house, Dev) and Cycle B B1 (customer shadow-mode on Prod).
- [ ] **100% alert capture** and **100% reconciliation** sustained over the clean-day streak (R1 closed via the Production single-reader path).
- [ ] RCA-001 (exact-expiry contract match) **verified closed** with evidence.

**Environment & operations**
- [ ] **Production pipeline deployed and healthy** with a **single, owned webhook-reader** path (no Dev/Prod contention).
- [ ] Per-account **session mapping** proven without leakage (R4 closed).
- [ ] **Session auto-re-auth** and **reconcile** verified under market-closed and restart conditions.
- [ ] Daily **reconciliation report** automated; logs in a single agreed location.
- [ ] **Rollback / stop-trading switch** in place (ability to disable execution instantly) — important now that orders are visible in the customer's IBKR Portal.

**Governance & sign-off**
- [ ] **Customer consent** on record for each real account used, **acknowledging that paper orders will appear in their IBKR Portal**.
- [ ] **Options permission** state documented per account (OPT vs STK-mode scope agreed).
- [ ] NDA/SOW in force; named personnel and access approvals current.
- [ ] **Client (Chandu/Bhargav) go/no-go sign-off** recorded.
- [ ] **Real-money** go-live treated as a **separate, explicit decision** after a successful production paper period — not covered by this Go.

---

## 8. Indicative timeline (paper-only)

```
Now ─────────────┬──────────────┬───────────────┬────────────────┬───────────────▶
 Cycle A (Dev): A1 ─▶ A2 ──────▶ A3 ──────────▶ A4 (continuous regression) ───────▶
 Cycle B (Prod):                  B0 gate ─▶ B1 ─▶ [Go] ─▶ B2 ─────▶ B3 ───────────▶
```
- **Production move: approved 28-Oct-2026** (environment decision already taken).
- Cycle A A1–A3 (Dev): ~1–1.5 weeks of trading days (A2 overlaps with current work).
- Cycle B B0–B3 (Prod): ~1.5–2 weeks of trading days, gated on A exit criteria; B1 is shadow-mode, B2 enables live customer-paper execution after the §7 Go.
- Production Go (§7): after ≥ 3–5 clean days + client sign-off — this is the go to **execute** on the customer paper account, the environment is already approved.

*(Durations are trading-day estimates; actual pace depends on daily alert volume and defect findings.)*

---

*Prepared by Dias.Works. All cycles use IBKR paper accounts (virtual money); no real-money trading is in scope for this plan. Cycle B runs on Production (approved 28-Oct-2026) so customer paper orders appear in the customer's IBKR Portal. Real-money go-live is a separate decision.*
