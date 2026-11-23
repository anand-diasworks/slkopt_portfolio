# Signals Integration (Phase 1) — Consolidated Action Items, Decisions & Dependencies

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Source:** Working sessions 14-Oct & 15-Oct-2026 (meeting notes + action-items CSV)
**Prepared by:** Dias.Works
**As of:** 15 October 2026

> Consolidated from the two working-session MoMs and the action-items tracker. Statuses reconciled against the meeting notes; `TBD` normalised to **Pending**. Where the tracker and notes disagreed, the notes were treated as authoritative (discrepancies called out in the notes column).

---

## 1. Action Items (Consolidated)

Legend: ✅ Closed · 🟠 In Progress / WIP · ⏳ Pending · ⛔ Blocked

### Closed

| # | Date | Action | Owner | Due | Status | Notes |
|---|------|--------|-------|-----|--------|-------|
| A1 | 14-Oct | Finalize self-review and send NDA draft to Shekar | Anand | 14-Oct (~1 hr) | ✅ Closed | Draft sent for review |
| A2 | 14-Oct | Demonstrate how to run/test the webhook service in the dev/local box | Vardhan | 14-Oct | ✅ Closed | For Dinesh's understanding |
| A3 | 14-Oct | Review webhook service code together with `appsettings.json` | Dinesh | 14-Oct | ✅ Closed | — |
| A4 | 14-Oct | Post blockers/risks/data needs in WhatsApp group (business → Chandu/Bhargav; technical → Shekar/Shimming) | Dinesh / Vardhan | Ongoing | ✅ Closed | Ongoing practice established |
| A5 | 14-Oct | Review previous Scoring KT recording (ML notebook / API walkthrough) | Dinesh / Prakyath | After IBKR priority | ✅ Closed | — |
| A6 | 15-Oct | Resolve Docker engine access issue on dev instance / VM | Vardhan / Dinesh | 15-Oct | ✅ Closed | Access-denied error resolved by Dinesh |
| A7 | 15-Oct | Share IBKR account details to be inserted into config/DB | Anand / Prasanna | — | ✅ Closed | Done |
| A8 | 15-Oct | Confirm where account configuration goes (`appsettings.json` vs DB) and whether an account-ID column is needed | Vardhan / Dinesh | — | ✅ Closed | Resolved per Dinesh's instructions |
| A9 | 15-Oct | Update webhook service files with the shared integration code | Vardhan | 15-Oct | ✅ Closed | Files updated (integration code pending testing — see A10) |

### In Progress / WIP

| # | Date | Action | Owner | Due | Status | Notes |
|---|------|--------|-------|-----|--------|-------|
| A10 | 15-Oct | Deploy the gateway Docker instance on the dev machine | Dinesh (with Vardhan) | After local testing | 🟠 WIP | Docker access resolved & docker-compose complete; **dev-instance deployment pending Vardhan's local testing**. (Tracker marked "Complete" — corrected per notes.) |
| A11 | 15-Oct | Follow the deployment guide to run the IBKR client-portal gateway (auto-login) as an Azure Container Instance | Vardhan (with Shekar) | After local test | 🟠 In Progress | Guide shared with Vardhan; execution follows dev-instance local test. (Tracker marked "Complete" — corrected per notes.) |

### Pending

| # | Date | Action | Owner | Due | Status | Notes |
|---|------|--------|-------|-----|--------|-------|
| A12 | 14-Oct | Review NDA draft; arrange signed copy via Vinod | Shekar / Vinod | After draft review | ⏳ Pending | NDA shared; awaiting signature |
| A13 | 15-Oct | Provide correct repo access and dev server access | Shekar | ASAP | ⏳ Pending | Gated on NDA signature |
| A14 | 14-Oct | Add filtering logic to IBKR handler (price ≥ 5, algo type, symbols) and straddle option-type detection | Dinesh | Before integration test | ⏳ Pending | Gap identified vs Tradier impl; straddles to be filtered out (Phase 1) |
| A15 | 14-Oct | Compare IBKR handler implementation with the Tradier implementation | Dinesh | Before integration test | ⏳ Pending | Filtering + entry/exit word detection parity |
| A16 | 14-Oct | Test handler locally with ~20 past alerts / Postman collection (read-only, no triggering) | Dinesh | Interim | ⏳ Pending | Interim validation ahead of live-alert test |
| A17 | 15-Oct | Grant write permission to only the 3 required tables; keep the rest read-only | Shekar | During setup | ⏳ Pending | Gated on NDA + dev-instance availability |
| A18 | 15-Oct | Validate end-to-end using the paper trading account during market hours (observe logs) | Dinesh | After integration & dev deployment | ⏳ Pending | Confirm logs + table persistence |

### Blocked

| # | Date | Action | Owner | Due | Status | Notes |
|---|------|--------|-------|-----|--------|-------|
| A19 | 14-Oct | Grant RDP access to the dev server (Azure instance) | Shekar | 17-Oct | ⛔ Blocked | Access provided but **blocked by IP instability**; also gated on NDA. (Tracker marked "Complete" — corrected per notes.) |

### Future Work (deferred)

| # | Date | Action | Owner | Due | Status | Notes |
|---|------|--------|-------|-----|--------|-------|
| A20 | 14-Oct | Move API key/credentials to DB/ENV instead of `appsettings.json` | Dinesh | Future | ⏳ Deferred | Good-practice improvement; for now test values commented out, not committed |
| A21 | 15-Oct | Fallback: deploy the Docker container into Azure if dev-instance Docker setup is not possible | Vardhan / Shekar | If blocked | ⏳ Contingent | Fallback path only if dev-instance route stays blocked |

---

## 2. Decisions Made (Consolidated)

### From 14-Oct session
| # | Decision |
|---|----------|
| D1 | **Dev server (Azure, via RDP) is the chosen path** for integration and testing; the local-only route is dropped. |
| D2 | **Dev environment points to the prod DB (read-only)** for testing, since live alerts feed only prod and there is a single subscription. |
| D3 | **Straddles are out of scope for now** and must be filtered out; straddle handling (call/put via strike description) deferred to Phase 2. |
| D4 | **Single account / single gateway** is the focus for initial testing; multi-gateway / multi-account support is future work. |
| D5 | **Credentials to move to DB/ENV** (future improvement); avoid committing secrets to `appsettings.json`. |
| D6 | **IBKR integration is the top priority this week**; Scoring KT deferred to the next day. |
| D7 | **Target: complete testing this week and promote to prod, then test live.** |

### From 15-Oct session
| # | Decision |
|---|----------|
| D8 | **Deploy the IBKR gateway as a Docker instance** (not a bare process) — contains dependencies and eases the later move to Azure. |
| D9 | **Connect to the prod DB with read-only access**, granting write permission **only to the three new tables** used by the utility code. |
| D10 | **Test using a paper account** so no real money is involved; verify logging and table population. |
| D11 | **Run on the dev instance locally first** during market hours (alerts feed only prod); move to Azure afterward. |
| D12 | **Grant dev server + repo access**, proceeding in parallel while the NDA is completed separately. |
| D13 | **Combine manual/unit tests** (stored proc, payload build) with the **end-to-end integration test** through the gateway. |
| D14 | **Definition of a successful test:** payload reaches IBKR, returns a **200 response with valid values**, and **persistence + logging** both complete correctly. |

---

## 3. Dependencies

### Closed
| # | Dependency | Resolved by | Notes |
|---|------------|-------------|-------|
| DP1 | Docker engine access on dev VM | Dinesh | Access-denied error resolved |
| DP2 | IBKR account details for config/DB | Anand / Prasanna | Shared |
| DP3 | Account configuration location decided (`appsettings.json` vs DB) | Vardhan / Dinesh | Confirmed |
| DP4 | Webhook service files updated | Vardhan | Done (testing pending) |
| DP5 | Database tables created (3 request/response tables) | Dias.Works | Created |

### Pending / Open
| # | Dependency | Owner | Blocks | Notes |
|---|------------|-------|--------|-------|
| DP6 | **NDA signature** | Shekar / Vinod | Repo access (A13), dev-server access (A19), 3-table write permission (A17) | Critical path — top blocker |
| DP7 | **Repository access** | Shekar | Dinesh's integration work | Gated on NDA |
| DP8 | **Dev server RDP access (stable)** | Shekar | Integration & local testing | Provided but blocked by **IP instability**; due 17-Oct |
| DP9 | **Write permission to the 3 tables** | Shekar | Utility code run on dev instance | Gated on NDA + dev instance |
| DP10 | **Dev-instance Docker deployment** | Dinesh / Vardhan | End-to-end paper test (A18) | WIP — follows local testing |
| DP11 | **Handler filtering + Tradier parity** | Dinesh | Integration test | Price ≥ 5, algo type, symbols, straddle filter-out |

---

## 4. Open Questions for Chandu

> Raised 19-Oct-2026. Awaiting confirmation from Chandu / Sleek Options.

| # | Date | Question | Raised by | Status |
|---|------|----------|-----------|--------|
| Q1 | 19-Oct | **IBKR gateway hosting (Dev).** The gateway isn't running right now — Docker Desktop on the VM shows no containers. We don't need a separate Azure Container Instance; it can run as a Docker container inside the **SODevServer2 VM** via the Docker Desktop already installed, and `sleek-web-api` reaches it locally on the same VM. **Please confirm this approach is fine** (run it here, not as a separate Azure resource) so it can be started the right way. | Dias.Works | ⏳ Open |
| Q2 | 19-Oct | **IBKR gateway hosting (Prod).** On the production side, do you want to run the IBKR Gateway **inside the PROD VM instance**, or run it as a **separate resource**? | Vardhan | ⏳ Open |
| Q3 | 19-Oct | **Live-alerts & database testing — market-hours window.** Live orders only fill during US market hours (gateway logged in + market open). The test will run during market hours, watching the debug logs to confirm each order; testing will be on the **paper account only**. **Please confirm it's OK to proceed during market hours.** | Dias.Works | ⏳ Open |

---

## 5. Critical Path (summary)

**NDA signature (DP6)** → repo + stable dev-server access (DP7, DP8) → handler filtering & parity (A14, A15) + dev-instance Docker deployment (A10, DP10) → write permission to 3 tables (A17) → **end-to-end paper-account validation (A18)** → promote to prod → live test.

The single most important unblock is the **NDA signature**, which currently gates three access dependencies.

---

*Dias.Works | Consolidated from 14-Oct and 15-Oct-2026 working-session minutes and the action-items tracker. Statuses reconciled against the meeting notes.*
