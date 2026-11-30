# Requirement (DRAFT) — Multi-User / Multi-Tenancy for IBKR Integration

| | |
|---|---|
| **Project** | Signals Integration — IBKR Integration (`#SignalsIntegration`) |
| **Document type** | Requirement draft (internal working document) |
| **Version / date** | Draft v0.1 — 10 Nov 2026 |
| **Prepared by** | Dias.Works |
| **Status** | DRAFT for discussion. Not yet agreed with Sleek Options. Phase-1 delivery remains single account (see §2.3). |
| **Change type** | Change to the initial approach, raised after sign-off and picked up during architecture and design (see §3) |

---

## 1. Purpose

Record the requirement to serve **multiple Sleek Options customers (users), each with their own IBKR account**, from one Integration Layer (IL), and capture how and why the connectivity approach changed to meet it. This is the "what and why". The "how" is in the technical approach document (§9).

---

## 2. Background and context

### 2.1 Original approach (at sign-off)
- The signed-off scope covers the Data Sync Layer and an **IBKR API Client** (authentication, contract resolution, request trigger, response handling). It does not mention multiple customer accounts.
- The initial connectivity assumption was the **IBKR Web API with third-party OAuth**, so that customers would not each have to run software locally. Scalability was described only as "future expansion for additional tickers and potential additional brokerage integrations".
- In the 16-Sep clarifications, the IBKR multi-account question (IBKR-C2) was answered in part: one provider licence, one session/loop per account, about 1–2 seconds per transaction, cache contract IDs, design asynchronously.

### 2.2 What changed (24-Sep and 26-Sep-2026)
- **24-Sep (IBKR connectivity options):** IBKR's reply indicated that API solutions (third-party Web API/OAuth) need an **upfront paid subscription**. On the client's direction, the team explored **TWS / IBKR Gateway** instead. Two ways to support multiple clients were agreed for investigation (1–2 days):
  1. Dockerised gateway connection, scaled as containers (one per client).
  2. Session persistence in the database to serve multiple client order requests (Dinesh's suggestion).
- **26-Sep (elaboration session):** The gateway approach was confirmed as the **preferred route**. The Web API **without** a gateway (third-party OAuth) was judged **high cost**. Two-layer authentication was clarified: platform-level credentials to run the gateway, and user-level credentials (the end client's IBKR username, password, and 2FA secret) to place orders. Multiple Docker instances share platform credentials but use distinct end-user credentials.
- **27–28 Sep (Dias.Works follow-up research):** The 2FA code cannot be obtained through an IBKR Authenticator API. Headless login depends on the account's TOTP secret (mobile authenticator set-up) and open-source tooling (IBeam, IBGA). IBKR does not officially support automated gateway login.

### 2.3 Current delivery position
- Phase 1 runs on a **single account / single gateway**. The 26-Oct decision was to continue with a single account and move to multi-account only after single-account testing works, because each extra account needs an additional gateway.
- Production go-live (03-Nov-2026) is single-account on a customer-visible account.
- The multi-customer capability is **deferred**: it appears as item D8 in the 05-Nov status report and as N9 in the internal follow-ups. This document turns it into a defined requirement so it can be scheduled.

---

## 3. Change summary

| Aspect | Initial approach (sign-off) | Revised approach (24/26-Sep) |
|---|---|---|
| Connectivity | IBKR Web API with third-party OAuth (no local software for customers) | IBKR Client Portal Gateway in Docker, headless auto-login |
| Why changed | n/a | Third-party OAuth/API route needs an upfront paid subscription (high cost); gateway route has no known IBKR fee |
| Multi-user model | Not specified | One gateway session per customer IBKR account; container-per-customer (preferred) or DB-persisted sessions |
| Customer credentials | Not specified | Customer IBKR username, password and 2FA secret held securely by the IL, used for headless login |
| Operational load | Low | Higher: session keep-alive, daily re-login, weekly re-auth, container lifecycle, secrets |

**Change-control note:** This is a change to the initial approach after sign-off. It arose during architecture and design rather than from a scope request. Impact on effort, schedule and responsibilities needs to be assessed and agreed with Sleek Options through the normal change process before multi-customer work starts. No commercial figures are included in this draft.

---

## 4. Definitions

| Term | Meaning |
|---|---|
| Customer / user | A Sleek Options subscriber who has linked their own IBKR account for automated order placement |
| Tenant | One customer and their IBKR account, with an isolated gateway session |
| IL | Integration Layer: webhook reader, mapper, IBKR client, persistence |
| Gateway | IBKR Client Portal Gateway instance holding one authenticated session |
| Session registry | The `gateway_sessions` table mapping accountId to gateway endpoint and status |

---

## 5. Functional requirements

| ID | Requirement | Priority |
|---|---|---|
| MT-F1 | The IL shall route each alert to the IBKR account of each subscribed customer, using `accountId` as the routing key. | Must |
| MT-F2 | Each customer account shall have its own isolated gateway session. One session shall never serve more than one IBKR username. | Must |
| MT-F3 | The system shall keep a session registry (accountId, endpoint, status, last authentication time) and resolve the endpoint per alert. | Must |
| MT-F4 | The system shall start (or restart) a customer's gateway on demand, wait for authentication, then route the alert. | Should |
| MT-F5 | Orders for one account shall be processed in sequence through that account's session (entry before exits, staged exits in order). | Must |
| MT-F6 | A failure, restart, or re-authentication for one customer shall not affect the others. | Must |
| MT-F7 | Each order, response, and error shall be logged and persisted with the accountId so it can be reconciled per customer. | Must |
| MT-F8 | A customer shall be onboarded and offboarded (credentials, enablement flag) without a code change. | Should |
| MT-F9 | Per-customer controls shall be supported: enabled/disabled, quantity rule, and permitted strategies (for example Primary only). | Should |
| MT-F10 | The system shall report per-customer status: session health, last order, last error. | Should |

---

## 6. Non-functional requirements

| ID | Requirement |
|---|---|
| MT-N1 | **Isolation:** no cross-account order, credential, or session leakage. This is verified by a multi-account soak test. |
| MT-N2 | **Security:** customer credentials and 2FA secrets are stored encrypted in a secret store (for example Key Vault), never in images, source, or config files. Access is least-privilege and logged. |
| MT-N3 | **Performance:** requests for different customers are sent concurrently, not in a single sequential loop. Contract IDs are cached. Allow about 1–2 seconds per IBKR round trip. |
| MT-N4 | **Session continuity:** automatic keep-alive and re-authentication. Daily gateway restart is handled. The weekly re-authentication is scheduled and alerted. |
| MT-N5 | **Capacity:** target number of concurrent customers is to be confirmed. The host is sized per gateway footprint, with an upgrade path to an orchestrated platform. |
| MT-N6 | **Resilience:** health checks, restart policy, and idempotent order submission so a reconnect does not create duplicate orders. |
| MT-N7 | **Observability:** logs carry the customer/account identifier. A daily per-customer reconciliation report is available. |
| MT-N8 | **Compliance:** customer consent, credential-custody terms, and data handling are covered in the commercial and NDA terms before any customer is enabled. |

---

## 7. Candidate solution options (summary)

| Option | Description | Pros | Cons | Position |
|---|---|---|---|---|
| A. Container per customer | One auto-launched gateway container per account, routed by accountId | Strong isolation; failures contained; matches IBKR one-session-per-username | Resource use grows per customer; many sessions to keep authenticated | **Preferred** (26-Sep) |
| B. DB-persisted sessions | Session state stored in the DB and a session manager serves requests | Fewer moving parts to deploy | Still needs one gateway session per username; limited isolation | Combined with A (session manager and registry) |
| C. Web API with third-party OAuth, no gateway | Direct token-based access | Scales cleanly; no daily login | Upfront paid subscription and IBKR onboarding | **Rejected for now on cost**; revisit if customer count grows |
| D. Self-service OAuth 1.0a | Direct access without gateway | Removes gateway and daily login | Availability for this account profile unconfirmed | Spike to confirm |

Details of A, with phases P0–P6, are in `Research\Tech-Approach-Multi-Account-Gateway-Containers.md`.

---

## 8. Assumptions, constraints, dependencies

**Assumptions**
- Each customer has their own IBKR account with options permission, funded or paper as appropriate.
- Customers provide their IBKR username, password and 2FA secret to the platform, with consent.
- Alerts remain Primary only. Straddles stay deferred (decision D3, 14-Oct).

**Constraints**
- IBKR allows one active brokerage session per username, so the same account cannot be logged in elsewhere (for example the IBKR mobile app or portal) while the automation holds the session.
- IBKR does not officially support automated gateway login. The solution relies on open-source tooling and is exposed to IBKR UI changes.
- Request limits apply per username (about 50 requests/second).

**Dependencies**
- Container host capacity and Docker Engine API access.
- Secret store and the `gateway_sessions` schema change.
- Customer-side IBKR set-up (mobile authenticator for the 2FA secret, options permission).
- Single-account validation completed first (current plan).

---

## 9. Related documents

- `Research\Tech-Approach-Multi-Account-Gateway-Containers.md`: container-per-customer design and phases.
- `Research\design\SleekOptions-IBKR-Architecture-Analysis.md`: connectivity and multi-tenancy analysis (one session per username, scaling unit).
- `Research\Deployment\Architecture-Recommendation-IL-Deployment.md`: deployment options.
- `Meetings\IBKR-Connectivity-Options-24-Sep-2026.md`, `Meetings\MoM-26-Sep-2026-Elaboration-Session.md`.
- `Meetings\Minutes of Meeting-26-Oct-2026.md` (§9, single account for now).
- `clarifications\Consolidated-Responses.md` (IBKR-C2).
- `clarifications\Follow-up-Items-Open-Actions-and-Questions.md` (N9, deferred).
- `Testing\Test-Plan-Paper-Trading-Progression.md` (risk R4, Cycle B3).

---

## 10. Open questions

1. How many concurrent customers are expected in the first release and over 12 months? This drives host sizing and the choice between a single host and an orchestrated platform.
2. Who owns customer onboarding (collecting credentials and the 2FA secret) and how is consent captured?
3. Will customers use dedicated IBKR accounts for automation, or also trade manually in the same account? The one-session rule affects this.
4. Per-customer trading rules (quantity, strategy filters, risk limits): who defines and maintains them?
5. Is the self-service OAuth 1.0a route (option D) available for this account profile? If so, is it worth a spike?
6. Secret store choice, and whether weekly manual re-authentication is acceptable operationally.
7. How will this change be handled commercially (change request, effort, schedule), and in which phase?
8. Responsibility boundary: which side owns customer IBKR account issues versus the IL? The existing addendum on responsibility boundary may need extending.

---

## 11. Suggested next steps

- Review this draft internally, then agree wording with Sleek Options.
- Raise the change through change control once the open questions in §10 (1, 2, 7) are answered.
- Add the agreed items to the follow-ups (N9) and to the status report on the tracked timeline, in client-facing wording.
- Complete single-account validation, then plan the multi-account isolation soak test (Test Plan Cycle B3).

---

## 12. Progress log

### TOTP pass-through research (follow-up item N13)
**Status:** In Progress. The 2FA private key was received on 29-Nov and research started on 30-Nov.

**Why it matters:** headless gateway login for each customer depends on the account's TOTP secret (§2.2, 27–28 Sep research). The research needs the **private key (TOTP secret) from the IBKR account security settings**. Handle it as a secret: do not record it in documents, chats or tickets.

**Earlier issue:** login to the IBKR test account (`sl*****26`) was blocked. IBKR sent the verification code by email to the registered address (`dw************ns@gmail.com`) and it was not received, so the security settings could not be opened.

| Date | Progress |
|---|---|
| 21-Nov-2026 | Anand and Chandu worked on the issue. Not resolved. |
| By 23-Nov-2026 | Anand called IBKR support. Support advised that Chandu call support himself to resolve it. |
| 23-Nov-2026 | Anand sent Chandu an email and a WhatsApp message with the request. |
| 29-Nov-2026 | Chandu provided the 2FA private key (a secret, not recorded here). |
| 30-Nov-2026 | Team research started. Mutyala Rao (Bobby) was given access to create a container and experiment with passing the dynamic TOTP, and has started. |
| Date not recorded | A test account was provided. It runs in its own new container while the research item resolves the multi-user, multi-container approach. Credentials are held only in the secure Excel workbook on SharePoint, not in this document. |

**Approach under research:** pass a dynamic TOTP into each customer's container. This is the route for the actual solution.

**Next step:** Bobby continues the container experiment, and the results are recorded here. Research owners: Mutyala Rao (Bobby) and Dinesh.

**Impact:** the outcome feeds multi-user headless login (MT-F2, MT-N4) and the container-per-customer requirement. Phase 1 single-account delivery is not affected.


---
Reviewed: Anand
Questions
1. Lets say in a 10 users scenario, When a container starts for 1  user, receive alerts and trades executed - does the container remain running always or does it stops in off-market hours?
2. How long does a an IBKR session running per user if 40-50 alerts expected in a day?
3. From the section 4 what dies Scale to Zero mean? Is it auto scaled down of containers?
4. Just to consolidate- VMis proving low cost with high self maintained infra. Otherwise it is Container Apps is best - it also offers managed services to some extent. Pls correct me if its understood wrong.

Dinesh's Reponses:

Yes it was like that only 
IBKR session  is valid for 24 hours if no user login at the same time with the same credentials and our login corn script validate and reauthenticate the session automationally if the session expires 
 
1. In a 10-user scenario, does each container run always or stop off-market?

It runs always (24×7) in our recommended config (min = max = 1). We deliberately keep it always-on because:
 
The IBKR gateway holds a persistent authenticated session. If the container stops, that session is lost and must re-login (browser/2FA) before it can trade again.

If it stopped off-market and an alert arrived at or just before open, there'd be a cold-start + re-login delay (~1–3 min for the 4–5 GB image) during which the trade could be missed.

So for all 10 users, all 10 containers stay running around the clock. You can stop them off-market to save cost (see Q3), but that trades away instant readiness — not recommended for live trading accounts.
 
2. How long does an IBKR session last per user with 40–50 alerts/day?

Alert volume is not the limiting factor — 40–50 alerts/day is light traffic, and the session easily handles it. What governs session length is IBKR's own session rules, not us:
 
The IBKR Client Portal session needs periodic keep-alive / re-validation, and IBKR enforces a daily reset (typically a scheduled restart around the early-morning maintenance window). So a session realistically lives from login until IBKR's daily reset.

Our gateway handles this automatically: the in-container auto-login driver re-logs-in on expiry and after the daily restart, so the session is continuously maintained without manual intervention.

Idle timeout also applies if nothing calls it for a long stretch — but with 40–50 alerts spread through the day plus the gateway's keep-alive, that's not a practical concern during market hours.

Net: effectively a continuous session per user, auto-renewed across IBKR's daily reset. 40–50 alerts/day is comfortably within capacity.
 
3. What does "Scale to Zero" mean? Is it auto scale-down of containers?

Yes — scale-to-zero means Container Apps automatically drops the number of running replicas to zero when there's no incoming traffic, so you pay $0 for compute while it's asleep, and it auto-starts (wakes) on the next request.
 
It's a cost-saver for ordinary web apps. We do NOT use it for the gateway because waking from zero means a cold start + re-login, and the IBKR session is lost while asleep — an alert arriving during the wake could be missed. That's why we set min = 1 (never scale below one running replica). It's listed in Section 4 as a limitation precisely because this otherwise-nice feature isn't usable for a live trading gateway.
 
4. Your consolidation — is it correct?

Yes, that's correct. To put it precisely:
 
VM = lowest cost at scale, but you self-manage the infrastructure (OS patching, Docker, HTTPS/certs, uptime, manual redeploys). Cheap in dollars, expensive in ongoing effort/risk.

Container Apps = fully managed (no server to patch, free HTTPS, in-place updates, scales cleanly to many users) at a somewhat higher per-user cost. Best balance of convenience + reliability.

One small refinement to your wording: Container Apps is fully managed, not just "managed to some extent" — you never touch an OS or a server. The thing it doesn't do for our case is scale-to-zero (by our choice), but that's a config decision, not a management gap.

ACI sits in between: managed like Container Apps, but it recreates the container on every image update and has no managed HTTPS — which is why it's the weakest of the three for this use case.

So your summary holds: VM = cheapest but self-managed; Container Apps = best overall with managed services. Just upgrade "managed to some extent" → "fully managed."
 