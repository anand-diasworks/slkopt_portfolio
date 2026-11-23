# Signals Integration — IBKR Connectivity Architecture (Analysis)

> **Developer reference.** Markdown companion to `SleekOptions-IBKR-Architecture-Analysis.html`.
> Findings on IBKR behaviour are drawn from IBKR's own Web API documentation (see References). Content rephrased for compliance with source licensing.

| | |
|---|---|
| **Project** | Signals Integration (Phase 1) — Data Sync Layer & IBKR Integration |
| **Source input** | `SleekOptions-IBKR-Architecture.xlsx` (Sheet1) |
| **Prepared by** | Dias.Works |
| **Scope** | Connectivity approach, multi-tenancy, scalability, 2FA automation |

---

## 1. Purpose

Reconstructs the proposed integration architecture from the source spreadsheet, validates its core assumptions against Interactive Brokers (IBKR) documentation, and gives a balanced view of what is sound, what needs correction, and what to watch on scalability.

---

## 2. Proposed Architecture (as captured)

Left-to-right flow across four layers, colour-coded in the source, with flow arrows (`---->` forward, `<-----` return).

```
┌────────────────────┐   ┌─────────────────────┐   ┌───────────────────────────┐   ┌────────────────────┐
│ Sleek Options       │   │ New Integration     │   │ Sleek Options – IBKR      │   │ IBKR APIs          │
│ (Source)            │   │ Layer               │   │ Docker (Multi-tenant)     │   │ (External)         │
├────────────────────┤   ├─────────────────────┤   ├───────────────────────────┤   ├────────────────────┤
│ Sleek Option DB     │   │ TradeTriggers       │   │ IBKR Gateway (container)  │   │ IBKR APIs          │
│ Alerts generation   │──▶│ Order: Entry        │──▶│ (repeat per client acct)  │──▶│ Call IBKR endpoint │
│ Event triggered     │   │ Order: Exit         │   │ Auth with 2FA code        │   │ Get 2FA code (?)   │
│ Webhook Call        │   │ Prepare Payload     │   │ Receive 2FA code          │   │ Auto execution     │
│                     │   │ Trigger             │   │ Connected to IBKR         │◀──│ Response from IBKR │
│                     │◀──│ Parse / Persist     │◀──│ Trigger Order API         │   │                    │
│                     │   │ IBKR response       │   │ Order response received   │   │                    │
└────────────────────┘   └─────────────────────┘   └───────────────────────────┘   └────────────────────┘

Sleek DB ----> Integration Layer ----> IBKR Docker (Gateway) ----> IBKR APIs   |   <----- responses flow back
```

### 2.1 Flow in words

1. An alert is generated in the **Sleek Options DB** and pushed via a **webhook** to the new Integration Layer.
2. The Integration Layer classifies it as an **entry** or **exit** order, prepares the payload, and triggers the containerized IBKR Gateway.
3. The **IBKR Docker** component authenticates (username + password + 2FA), holds an authenticated Gateway session, and calls the IBKR order endpoint.
4. IBKR executes and returns a response, which flows back to the Integration Layer to be **parsed and persisted**.
5. Multi-tenancy is proposed by running **one container per client account**.

---

## 3. Validation of Stated Assumptions

| Claim | Verdict | Assessment |
|---|---|---|
| IBKR Gateway at the integration layer is the **only possible way** to use the Web API. | **Partly true** | True for the **Client Portal Web API** (requires the Client Portal Gateway as intermediary). Not the only option overall: **OAuth 1.0a** allows requests directly to `api.ibkr.com` with **no intermediary Gateway**, and IBKR is consolidating toward an **OAuth 2.0** Web API. Holds only if we stay on the Client Portal Gateway route. |
| It **doesn't need API keys**. | **Accurate** | Correct for the Gateway route — auth is by interactive user login (username, password, 2FA), not issued API keys. Trade-off: the OAuth routes *do* use keys/tokens but remove the daily-login problem. |
| **Restart the Gateway every 24 hours.** | **Accurate** | A Web API session stays authenticated for **up to 24 hours**, resetting at midnight (NY / Zug / Hong Kong depending on nearest connection). Separately, the brokerage session times out after **~5 min idle** unless `/tickle` is called (~every minute). TWS/Gateway also enforces daily auto-restart and weekly manual re-auth. |

> ⚠️ **Critical correction — multi-tenancy model**
> IBKR enforces **one active brokerage session per username** across *all* platforms (TWS, Client Portal, Mobile, Web API). "One container **per order** per end user" is not workable: multiple containers logging in with the *same* username evict each other (competing sessions), and a client cannot run the automation and watch their own account at the same time. The correct scaling unit is **one authenticated session per distinct account/username** — not per order. Orders for a given account must be **serialized** through that account's single session.

---

## 4. Unbiased Analysis — Pros & Cons

### 4.1 Strengths

- **Clean separation of concerns.** Source DB → Integration Layer → Gateway → IBKR is a sound, testable layering with a clear webhook contract.
- **Containerizing the Gateway is the right instinct.** The community solves headless Gateway operation this way (IBeam and similar drive login + TOTP in a container with a virtual display). Isolates the messy interactive login from business logic.
- **No upfront IBKR fee on this route.** The Client Portal Gateway path avoids the paid third-party OAuth onboarding cost discussed with IBKR.
- **Response persistence is included.** Parsing/persisting IBKR responses back into the DB closes the loop for reconciliation and auditing.

### 4.2 Weaknesses & risks

- **Single-session constraint (highest impact).** The "container per order" idea conflicts with IBKR's one-session-per-username rule. Needs redesign to one long-lived session per account.
- **Automated login is unsupported by IBKR.** IBKR explicitly does not support automated Client Portal Gateway authentication. Working solutions drive the login UI and inject a TOTP secret — brittle across IBKR UI changes and a maintenance burden.
- **2FA secret custody.** The IBKR Authenticator exposes **no public API** to fetch the code. Headless login instead requires the client's **TOTP seed / private key** to generate codes server-side — a significant trust, security, and compliance consideration when trading on behalf of end clients.
- **Idle timeout.** Each session needs a `/tickle` keep-alive (~every minute) plus daily re-auth handling and weekly manual re-auth, or orders will silently fail on a dropped session.
- **Rate limits.** ~**50 requests/second per username** and ~50 orders/sec. Fine per account, but a shared integration layer fanning out to many accounts must respect per-username pacing.
- **Compliance of trading for third-party clients.** Programmatically trading in an end client's account raises the questions IBKR's third-party OAuth program is designed to address — the unpaid Gateway route sidesteps the fee but not the underlying question.

---

## 5. Scalability Assessment & Recommendations

> **Right scaling unit:** scale by **authenticated account session**, not by order. One containerized Gateway (or one OAuth token set) per distinct IBKR username; orders for that account are queued and executed sequentially through its session.

### 5.1 If staying on the containerized Gateway route

- **One container per account, not per order.** Long-lived container holds the session; a per-account queue serializes entry/exit orders.
- **Session manager service.** Tracks each account's session state, runs `/tickle` keep-alives, handles the midnight re-auth, and surfaces "needs manual re-auth" (weekly) events. Matches the database-persisted session-management direction already discussed by the team.
- **Density limits.** Each Gateway container carries a Java runtime + headless browser footprint (typically a few hundred MB RAM each). Budget host capacity; dozens of accounts per host are realistic, hundreds imply orchestration (Kubernetes) and cost planning.
- **Resilience.** Health checks, auto-restart on session death, and idempotent order submission (client order IDs) to avoid duplicate orders after a reconnect.
- **Secret management.** Store TOTP seeds and credentials in a secrets vault (not in images or env files); encrypt at rest; scope access tightly.

### 5.2 Alternative worth evaluating — OAuth 1.0a

- Removes the intermediary Gateway and the daily interactive-login problem: requests go directly to `api.ibkr.com` using tokens, which scales more cleanly for many accounts.
- Trade-offs: requires IBKR approval/onboarding (compliance review, Web API agreement) and key management; the self-service OAuth 1.0a path differs from the paid third-party OAuth program discussed earlier and should be scoped directly with IBKR.
- **Recommendation:** run a small **spike** to confirm whether self-service OAuth 1.0a is available for this account profile before committing to Gateway-container density work.

### 5.3 Practicality verdict

Practical for a **controlled paper-trading / pilot phase and a modest number of live accounts**, provided the multi-tenancy unit is corrected to per-account sessions and a session manager handles keep-alive and re-auth. For large-scale multi-tenant growth, the containerized-Gateway approach becomes operationally heavy; OAuth-based authentication should be assessed in parallel as the longer-term path.

---

## 6. 2FA Automation — Open-Source Options & Approaches

The design's open question was whether the IBKR Authenticator exposes an API to fetch the 2FA code. **It does not.** However, an established open-source ecosystem solves headless 2FA for IB Gateway / Client Portal Gateway in other ways.

> **Core insight:** IBKR's mobile "IB Key" generates TOTP codes internally and does not hand you the seed. But during Secure Login System setup you can instead choose **Mobile Authentication (authenticator app)**, where IBKR shows a QR code and a **base32 secret**. Capturing that secret lets any TOTP library (e.g. `pyotp`) generate valid codes programmatically — this is what makes unattended login possible.

### 6.1 Approaches (by how the code is obtained)

| Approach | How it works | Trade-offs |
|---|---|---|
| **TOTP seed + generator** (most common) | Store the base32 TOTP secret; generate the 6-digit code on demand with a TOTP library. Fully unattended. | Cleanest for automation. Requires custody of the raw TOTP seed (sensitive). Needs a short expiry buffer so a code doesn't expire mid-submission. |
| **SMS / message relay** | 2FA code arrives by SMS and is read programmatically (e.g. Google Messages web session, or a Twilio number registered with IBKR). | Avoids holding a TOTP seed, but adds an SMS-channel dependency and its own auth; more moving parts. |
| **External request handler** | Automation asks an external service (your own endpoint) for the current code over HTTP. | Most flexible; shifts responsibility for producing the code to a component you build/operate. |
| **Manual / push approval** | A person approves the IBKR Mobile push notification at login. | No secrets to store, but not unattended — unsuitable for automated trading at scale. |

### 6.2 Notable open-source projects

| Project | Target | What it provides |
|---|---|---|
| **IBeam** (Voyz/ibeam) | Client Portal Web API Gateway | Maintains a continuous headless Gateway session; pluggable 2FA handlers — `PYOTP` (TOTP seed), Google Messages (SMS), external HTTP request, or custom. Most widely used for the Web API route. |
| **IBC** (IbcAlpha/IBC) | TWS & IB Gateway | De-facto standard for hands-free TWS/Gateway operation — watches for login dialogs and acts automatically. |
| **ibga** (heshiming/ibga) | IB Gateway (Docker) | Headless IB Gateway container image with scripts automating login interaction, including 2FA. |
| **ibg-controller** (code-hustler-ft3d) | IB Gateway (Docker) | Python controller + in-JVM agent as an IBC alternative; drives login including TOTP 2FA, applies API config, monitors re-auth events. |
| **IBAutomater** (QuantConnect) | IB Gateway | Automates Gateway start/stop/restart and automated logins; used within LEAN. |
| **ib-gateway-service** (michaeljherrmann) | Client Portal Gateway | Node service that programmatically launches and logs into the Gateway; supports SMS 2FA via a Twilio number registered with IBKR. |

General-purpose open-source TOTP authenticator apps (e.g. Aegis, Stratum on Android) can hold the same seed as a human-usable backup alongside the server-side generator.

### 6.3 Recommendation for this integration

- **Web API (Client Portal Gateway) route:** use **IBeam** with the `PYOTP` handler for unattended 2FA. Set each account up under IBKR's *Mobile Authentication* (authenticator app) so a TOTP seed is available.
- **TWS/IB Gateway route:** use **IBC** (or a Docker image bundling IBC) for hands-free login.
- **Secret custody is the gating concern.** The TOTP seed is as sensitive as the password. Store in a secrets vault, encrypt at rest, restrict access, and treat each end-client's seed under an explicit consent/authorisation agreement. This is a client-by-client trust decision, not just technical.
- **Reliability details:** include a code-expiry buffer (regenerate if the current code is about to roll over), and combine with the session keep-alive and daily/weekly re-auth handling from Section 5.

> ⚠️ **Caveat:** these are community/open-source tools, not IBKR-supported products, and they automate a flow IBKR does not officially support for the Client Portal Gateway. Proven in practice but carry maintenance risk when IBKR changes its login flow, and they require holding end-client 2FA secrets. **Validate licensing before embedding any project**, and confirm the approach with IBKR and with each client's consent.

---

## 7. References (IBKR & ecosystem)

Sources reviewed for this assessment. Content was rephrased for compliance with licensing restrictions.

- [IBKR — Web API Authentication FAQ](https://www.interactivebrokers.com/docs/web-api/authentication/faq) (5-min idle timeout, `/tickle`, 24-hour session reset)
- [IBKR — Client Portal Gateway FAQ](https://www.interactivebrokers.com/docs/web-api/authentication/cpgw/client-portal-gateway-faq) (automated authentication not supported)
- [IBKR — Session Authentication](https://www.interactivebrokers.com/docs/web-api/authentication/sessions) and [Managing Multiple Sessions](https://www.interactivebrokers.com/docs/web-api/authentication/multiple-sessions) (one brokerage session per username)
- [IBKR — Pacing Limitations](https://www.interactivebrokers.com/docs/web-api/trading/usage-and-availability/pacing-limitations) (~50 requests/sec per username)
- [IBKR — OAuth 1.0a](https://www.interactivebrokers.com/docs/web-api/authentication/oauth-1a) (direct access to `api.ibkr.com`, no intermediary Gateway) and [Trading Access for Third Parties](https://www.interactivebrokers.com/docs/web-api/trading/getting-started/trading-access-for-third-parties)
- [IBKR — unified Web API moving to OAuth 2.0](https://www.interactivebrokers.com/campus/ibkr-api-page/web-api-trading/)
- [IBeam](https://github.com/Voyz/ibeam) and its [Two-Factor Authentication wiki](https://github.com/Voyz/ibeam/wiki/Two-Factor-Authentication) (PYOTP / SMS / external 2FA handlers)
- [IBC](https://github.com/IbcAlpha/IBC), [ibga](https://github.com/heshiming/ibga), [ibg-controller](https://github.com/code-hustler-ft3d/ibg-controller), [IBAutomater](https://github.com/QuantConnect/IBAutomater), [ib-gateway-service](https://github.com/michaeljherrmann/ib-gateway-service) (headless Gateway login + 2FA automation — community tooling)

---

*www.dias.works | Copyright © 2026 Dias.Works. All rights reserved. — Architecture analysis, Signals Integration (Phase 1).*
