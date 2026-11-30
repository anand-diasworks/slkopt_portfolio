# Signals Integration (Phase 1) — Follow-up Items & Next Steps

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Prepared by:** Dias.Works
**Purpose:** Live list of pending action items, open questions, and next steps across all tracks. Closed items shown for context; superseded by current state.
**Last updated:** 06 November 2026. N12 and C5 added later (Nov-2026) after Bhargav's symbol-scope clarification. N13 added 23-Nov-2026 under Track 1 (TOTP research) and updated 30-Nov-2026 (2FA key received, research started). Other items have not been refreshed since 06-Nov.

> Legend: ✅ Complete · 🟠 In Progress / WIP · ⏳ Pending · ⛔ Blocked · 🔵 Deferred · ❓ Open question

---

## Current state (as of 06-Nov-2026)

| Milestone | Status |
|-----------|--------|
| Production deployment | ✅ Done — 03-Nov-2026 |
| IBKR Gateway location | Dev instance (Docker); IL code on Azure Prod pointing to Prod as named URL |
| 03–05 Nov live-alert window | ✅ Completed — 386 alerts, 159 orders placed, all counts reconcile |
| RCA-001 (expiry match) | ✅ Closed — confirmed effective via Nov 3–5 window |
| RCA-002 (C: drive / infra) | ✅ Closed — resolved by Production move |
| RCA-003 (exit→entry match) | ✅ Closed — confirmed effective via Nov 3–5 window |
| Nov 5 fill anomaly | ✅ Closed 06-Nov — pending orders observed Filled after the market open; non-defect (trigger not independently confirmed) |
| Symbol scope for IBKR | ✅ Clarified (N12) — all alerts go to IBKR; the 12 symbols are a Tradier sample; per-user focus lists apply when set |

---

## 1. Next Steps — IBKR Integration

### Track 1 · Customer Paper Trading on Production
| # | Action | Owner | Status | Notes |
|---|--------|-------|--------|-------|
| N1 | Set up **customer paper trading account** in Production | SleekOptions | ⏳ Pending | Customer-specific IBKR paper account provisioned; `gateway_sessions` mapping configured |
| N2 | Observe customer paper trading for a **few days to a week** | Dias.Works + SleekOptions | ⏳ Pending | Monitor every alert vs customer IBKR Portal; daily reconciliation; gather customer feedback |
| N3 | Collect **customer feedback** and assess readiness to progress | SleekOptions (Chandu/Bhargav) | ⏳ Pending | Customer experience on paper before any production consideration |
| N4 | Resolve **IT options permission** on paper account `DUR292360` | SleekOptions | ⏳ Pending | IT Put 190 rejected ×2 on 03-Nov due to missing strategy tier permission |
| N5 | Address **MRK both-sides race condition** (entry-confirmation wait before exit) | Dias.Works (Dinesh) | ⏳ Pending — next iteration | Hold exit until entry order confirmed; add to dev backlog |
| N6 | **Nov 5 fill anomaly** — pending orders | Dias.Works + SleekOptions | ✅ Closed 06-Nov | Most 05-Nov `PreSubmitted`/`PendingSubmit` orders observed Filled after the 06-Nov open. Specific trigger not independently confirmed; non-defect. The account-side market-data check (S2 in the 05-Nov status report) is no longer needed to unblock. See OBS-008 |
| N10 | Check why **MS 192.5 Call (Nov-20)** is unavailable at IBKR | Dias.Works (Dinesh) | ⏳ Pending — low priority | Not executed on 04, 05 and 06 Nov. Confirm whether the strike is listed at IBKR or the alert data needs review |
| N11 | Reconcile **order counts** between the 03–05 Nov summary and the 3–6 Nov orders report | Dias.Works | ⏳ Pending — quick check | 159 placed vs `ibkr_orders` ids 102–259 (158 rows); correct the 3–6 Nov report footer wording on excluded rows |
| N12 | **Symbol scope for IBKR** — are alerts outside the 12 scoped symbols to be blocked? | Dias.Works (Anand) | ✅ Resolved — clarified by Bhargav (Nov-2026) | **No filter.** The 12 symbols (QQQ, SPY, NVDA, MSFT, SMH, AMZN, META, TSLA, AMD, PLTR, MU, AAPL) are a sample sent to individual users on Tradier, which has a 100K paper limit. The IBKR paper account is 1M, so **send all alerts to IBKR**. If a user has chosen focus symbols, send only those. For live trading the list is the user's focus list or 10–15 Sleek Options favourites. Vardhan's comment (block symbols outside the 12) is superseded. Answered directly by Bhargav, not validated with Chandu |
| N12a | Confirm the IL **symbol allow-list is open for IBKR** (all symbols pass) | Dias.Works (Dinesh) | ⏳ Pending — quick check | The data suggests it already is: all 13 entry orders on 10-Nov and 12 of 17 on 13-Nov were outside the 12. Confirm the config value and record it |
| N12b | **RY (10-Nov) is a bug, not a scope exclusion** — ambiguous-ticker contract lookup fix and re-test | Dias.Works (Dinesh) | ⏳ Pending — re-test after redeploy | RY 200 Put Nov-20 returned NOT_EXECUTED. Fix applied (US-listed optionable underlying selected) but not confirmed. Do not close until an RY alert resolves and fills. Also check whether ZS and C failed for the same reason. See `Testing/daily-test-report/Client-Account-DUR337741/10-Nov-2026/NotExecuted-Analysis.txt` |
| N12c | Record that the **"12 tickers" in the scope documents is a Tradier sample**, not an IBKR limit; reword at next revision | Dias.Works (Anand) | ⏳ Pending | `Deliverables/ProjectDocs/1-Scope-and-Deliverables.html` ("Tickers (12)") and `WorkingFiles/0-Requirement-Context-v2.md`. The Statement of Work does not name the tickers |
| N12d | Add the **per-user focus-symbol rule** to the multi-tenancy requirement (MT-F9) | Dias.Works (Anand) | ⏳ Pending | If a user has a focus list, send only those alerts; live accounts use the user's list or 10–15 Sleek Options favourites. See `clarifications/Requirement-Multi-User-Multi-Tenancy-DRAFT.md` |
| N13 | **TOTP pass-through research** for headless gateway login (multi-user context, see MT requirement §2.2 and §12) | Dias.Works (Mutyala Rao "Bobby" and Dinesh, research) · Anand / Chandu (account access) | 🟠 In Progress — research under way | **Approach:** pass a dynamic TOTP into each customer's container. This is the route for the actual solution. **29-Nov:** Chandu provided the 2FA private key (a secret, not recorded here). **30-Nov:** team research started. Mutyala Rao (Bobby) was given access to create a container and experiment with passing the dynamic TOTP, and has started. **Test account:** provided. It runs in its own new container, which is how the multi-user, multi-container approach is being tried out. The research item resolves that approach. Credentials are held only in the secure Excel workbook on SharePoint, not in this document. **Earlier (21–23 Nov):** login to the test account (`sl*****26`) was blocked because the verification code email (`dw************ns@gmail.com`) was not received. Anand and Chandu tried to resolve it, Anand called IBKR support, and Anand emailed and messaged Chandu on 23-Nov. **Next:** record the results of the container experiment. |

### Track 2 · Production Model (Infrastructure)
| # | Action | Owner | Status | Notes |
|---|--------|-------|--------|-------|
| N7 | Finalise **Container Apps vs VM** decision for the IL | Dias.Works (Architect) + SleekOptions | ⏳ Pending — awaiting client architect review | See `Research/Deployment/Architecture-Recommendation-IL-Deployment.md` |
| N8 | Define **IBKR Gateway restart cadence** (scheduled restarts frequency) | Dias.Works | ⏳ Pending | Gateway session management; schedule daily/session restarts |
| N9 | Design and implement **multiple customer support** (container-per-customer) | Dias.Works | 🔵 Deferred | Follows single-customer validation; see `Research/Tech-Approach-Multi-Account-Gateway-Containers.md` |

---

## 2. Next Steps — Scoring Model

| # | Action | Owner | Status | Notes |
|---|--------|-------|--------|-------|
| S1 | Scoring model team working **locally with test symbols** | Dias.Works (Prakyath) | 🟠 In Progress | Baseline prototype with the existing model.pkl; daily meetings established |
| S2 | **2-week cadence meetings** set up | Dias.Works + SleekOptions | ✅ Done | Daily meetings ongoing for the 2-week sprint |
| S3 | **Scoring model deployment** (FastAPI → Azure Function or equivalent) | Dias.Works (Prakyath) | 🟠 In Progress — within 2-week cadence | Deploy existing model as a prototype/baseline first; model improvement later |
| S4 | **Score column integration** — store score in DB, call from API at the right point | Dias.Works | ⏳ Pending | Integrate and test with existing model.pkl |
| S5 | **Production Operations & Maintenance handover from Vardhan** | Dias.Works + SleekOptions (Vardhan) | ⏳ Pending — within 2-week cadence | Planned within the same 2-week sprint; includes Scoring track and Prod Ops |
| S6 | Formalise **Scoring Model project scope** and sign off respective **SoW** | Dias.Works + SleekOptions | ⏳ Pending | Scope to be agreed; SoW to follow |
| S7 | Formalise **Production Operations & Maintenance project scope** and sign off **SoW** | Dias.Works + SleekOptions | ⏳ Pending | Separate SoW for Prod Support & Maintenance track |

---

## 3. SleekOptions Follow-ups (Client-side)

| # | Item | Owner | Status | Notes |
|---|------|-------|--------|-------|
| C1 | **NDA sign-off** | SleekOptions (Chandu/Vinod) | ⏳ Pending | Bhargav's revised Texas-law NDA under review; Dias.Works counter-markup to follow |
| C2 | **Jira setup** — backlog, issues and defect tracking | SleekOptions | ⏳ Pending | Agreed need for a structured backlog; Jira to be provisioned and set up by SleekOptions |
| C3 | Customer paper account provisioned and **consent on file** | SleekOptions | ⏳ Pending — gates N1 | Written consent before customer paper orders placed (NDA §5.3; test plan B0 gate) |
| C4 | Enable **options strategy tier** on paper account `DUR292360` | SleekOptions | ⏳ Pending — gates IT trades | Required for IT Put strategy to execute without permission rejection |
| C5 | Confirm the **RY alert details** (10-Nov) | SleekOptions (Bhargav / Chandu) | ⏳ Pending | Is the alerted RY the NYSE-listed Royal Bank of Canada, and was the Nov-20 200 Put listed on 10-Nov? Supports N12b. Bhargav has already confirmed RY is not blocked by the 12-symbol list |

---

## 4. Internal Dias.Works Follow-ups

| # | Item | Owner | Status | Notes |
|---|------|-------|--------|-------|
| I1 | **Pending payment from SleekOptions** | Anand / Vinod | ⏳ Pending — chase | Outstanding payment to be followed up with Chandu |
| I2 | **Architecture decision — Production Model** | Dias.Works Architect | ⏳ Pending — in review | Container Apps vs Docker VM; see `Research/Deployment/Architecture-Recommendation-IL-Deployment.md`; awaiting tech lead then client architect review |
| I3 | **IBKR Gateway management** — scheduled restart frequency, session health | Dinesh | ⏳ Pending | Define and implement a restart/health schedule for the gateway in Production |
| I4 | **Multiple customer support design** | Dias.Works (Architect + Dinesh) | 🔵 Deferred | Container-per-customer approach defined; implementation after single-customer validation |
| I5 | MRK both-sides race condition — **entry-confirmation wait** before exit | Dinesh | ⏳ Pending — next iteration | Add to dev backlog; implement in next iteration |
| I6 | UI-vs-webhook **filtering mismatch** investigation | Dinesh | 🟠 WIP | Alerts not on the SleekOptions UI still reaching webhook; stored procedure vs DB trigger alignment (26-Oct MoM Action #3) |

---

## 5. Previously completed (for reference)

| # | Item | Completed |
|---|------|-----------|
| A10 | Gateway Docker instance deployed on dev machine | Oct 2026 |
| A11 | IBKR gateway auto-login running (Azure) | Oct 2026 |
| A14/A15 | Handler filtering (price ≥ 5, algo type, symbols) + Tradier parity | Oct 2026 |
| A18 | End-to-end paper trading validation (single-leg Primary) | Oct 2026 |
| RCA-001 fix | Exact expiry-date match in contract resolution | Oct 2026 — confirmed via Nov 3–5 |
| RCA-002 | C: drive infra issue resolved by Production move | 28-Oct / 03-Nov 2026 |
| RCA-003 fix | Exit→Entry correspondence check + account match on exit | Oct 2026 — confirmed via Nov 3–5 |
| Prod deployment | IL code deployed to Azure Production | 03-Nov-2026 |
| 03–05 Nov window | 386 alerts processed; 159 orders placed; all reconcile | 05-Nov-2026 |
| Nov 5 fill status closed | Pending orders observed Filled after 06-Nov open; 3–6 Nov orders report validated (118 groups, 210 legs, 207 accepted, 3 rejected, 6 not executed) | 06-Nov-2026 |
| N12 symbol scope | Bhargav confirmed there is no 12-symbol limit for IBKR; all alerts are sent; per-user focus symbols apply when set | Nov-2026 |

---

## 6. Immediate focus

1. **Set up customer paper trading account on Production** (N1) — gates the next observable test cycle and customer feedback loop.
2. **Follow up on NDA sign-off** (C1) — still the formal blocker for permanent access/commercial formalisation.
3. **Jira setup** (C2) — needed to track the growing backlog of improvements and defects (MRK race condition, IT permission, UI-vs-webhook filter, etc.).
4. **Scoring model deployment within 2-week sprint** (S3) — confirm progress and deployment date with Prakyath.
5. **Pending payment chase** (I1) — internal priority.
6. **Architecture decision** (I2/N7) — tech lead to review `Architecture-Recommendation-IL-Deployment.md` and confirm Container Apps vs VM before client architect review.
7. **Dynamic TOTP pass-through research** (N13) — Bobby experimenting with a customer container since 30-Nov. Record the results.

---

*Dias.Works | Follow-up items, next steps, and open actions — Signals Integration Phase 1. Updated 05-Nov-2026 to reflect 03-Nov Production deployment and 03–05 Nov test window outcomes. N12 and C5 added after Bhargav's symbol-scope clarification (Nov-2026).*
