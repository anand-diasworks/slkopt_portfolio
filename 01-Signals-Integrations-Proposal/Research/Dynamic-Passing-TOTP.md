# Approach — Dynamic Passing of TOTP into the Customer Gateway Container

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Prepared by:** Dias.Works
**Status:** DRAFT v0.1. Research in progress under follow-up item **N13**. Not yet validated by the container experiment.
**Related:** `clarifications/Requirement-Multi-User-Multi-Tenancy-DRAFT.md` (§12 progress log), `Research/Tech-Approach-Multi-Account-Gateway-Containers.md`, `Research/design/SleekOptions-IBKR-Architecture-Analysis.md` (§6)

> **Handling rule:** this document contains no real secrets, account names or codes. All values are placeholders. The customer's TOTP private key is a secret. Never write it into documents, chats, tickets, images, logs or source.

---

## 1. Purpose and scope

Define how the **one-time code (TOTP)** that IBKR asks for at gateway login is produced from the customer's **TOTP private key (base32 secret)** and delivered to that customer's own gateway container, without a person in the loop.

In scope: how the code is generated, where the key lives, and how the code reaches the login step. Out of scope: container launch and routing (see the container-per-customer approach) and the commercial and consent terms (see the requirement draft).

---

## 2. Background

- Each customer container logs in to the IBKR Client Portal Gateway with the customer's username, password and a second factor. IBKR does not officially support automated login to this gateway, so the login is driven by community tooling that fills the login page.
- IBKR's **IB Key** (the IBKR Mobile app) keeps its secret inside the app and does not hand it out. IBKR's **Mobile Authenticator** option (a standard authenticator app) shows a QR code and a base32 secret during setup. With that secret, any RFC 6238 TOTP library can produce the same 6-digit code the app shows. This is what makes unattended login possible.
- The team received a customer-style 2FA private key on 29-Nov and began research on 30-Nov. **Stated direction:** produce the TOTP dynamically from the key and pass it into the customer's container at login time.

---

## 3. Constraints that shape the options

| # | Constraint | Source |
|---|---|---|
| C1 | The account must use **one** second-factor method that a machine can answer, the Mobile Authenticator (TOTP). IB Key push needs a person to approve. Switching methods mid-login can get the session kicked. | IBKR guides; ibg-controller README |
| C2 | TOTP codes change every 30 seconds. A code close to expiry can fail because IBKR validates it a few seconds after submission. Use a **buffer of at least 8 seconds** before expiry. | IBeam wiki and issue 279 |
| C3 | Repeated wrong codes lock the account. IBeam's wiki reports a **24-hour lock-out after 10 consecutive failed logins**. Cap the retries. | IBeam wiki |
| C4 | The container clock must be accurate (NTP). TOTP depends on time, and drift causes silent failures. | RFC 6238 and pyotp documentation |
| C5 | One brokerage session per username. Do not log in to the same account elsewhere while the container holds the session. | IBKR documentation (see the architecture analysis) |
| C6 | IBKR forces a full re-authentication roughly weekly and restarts the gateway daily. The code path must work unattended each time. | ibg-controller README; architecture analysis §5 |
| C7 | Whoever holds the TOTP secret plus the password holds both factors. Custody, access and audit matter more than the code mechanics. | ibg-controller README; architecture analysis §6.3 |

---

## 4. Options for delivering the code

### Option 1 — Secret in the container, code generated in the container
The customer's TOTP secret is injected into the container as a platform secret or secret file. A login handler inside the container computes the code each time IBKR asks.

- **Existing implementations:** IBeam `PYOTP` handler or a custom handler (`IBEAM_TWO_FA_HANDLER`, secret in an environment variable); ibg-controller (`TWOFACTOR_CODE` or `TWOFACTOR_CODE_FILE`, computed with the Python standard library); ib-gateway-service (secret sent in the login request body, not stored); the hartza-capital IBC fork (`Ib2FA` setting).
- **Pros:** simplest. No extra service. Works offline from our other systems. Several proven handlers.
- **Cons:** every container holds a long-lived secret. A compromised container exposes both factors. Secrets in environment variables can appear in container inspection and logs unless a secret file or platform secret is used.

### Option 2 — Central TOTP service, only the short-lived code enters the container
A small internal service holds the secrets (or reads them from the vault). The container's login handler asks the service for the current code for **its own** account and receives only a 6-digit code.

- **Existing implementations:** IBeam `EXTERNAL_REQUEST` handler (configurable URL, method, headers, params and timeout), or a custom handler that calls the service. IBeam's wiki shows the pattern with an SMS-based example. The same hook works for a TOTP service. We would build the service.
- **Pros:** matches the stated direction (dynamic code passed in). The long-lived secret never enters the customer container. One place to audit, rate-limit and rotate. Can enforce one code request per login attempt.
- **Cons:** a new component that must be highly available (login fails if it is down). It becomes a high-value target holding every secret, so it needs strong hardening. Containers must authenticate to it.

### Option 3 — Container fetches the secret from the vault at start, generates locally
The container uses a managed identity to read its own customer's secret from the vault at start-up, then behaves as in Option 1. The secret is still in container memory.

- **Existing implementations:** platform secrets and Key Vault references (Azure Container Apps), or a start-up script. Handlers as in Option 1.
- **Pros:** secrets are not in the image or deployment files. Platform handles rotation. No new service.
- **Cons:** the secret is still inside every container. Needs per-container vault access that is scoped to one secret.

### Option 4 — Launcher pushes the secret (or code) at login time
The launcher service calls the gateway wrapper's control API when it starts or re-authenticates a container, passing the secret or a fresh code for that one login.

- **Existing implementation:** ib-gateway-service exposes `POST` to start and `PUT` to authenticate with username, password and TOTP secret, and says it does not persist the secret.
- **Pros:** the secret is held only by the launcher, and only for the moment of login.
- **Cons:** the wrapper's login is HTTP-based, a different mechanism from browser-driven tools. Its maturity and fit with our gateway version need checking. The launcher becomes the secret holder.

### Option 5 — SMS relay (not recommended)
The code arrives by SMS to a number we control and is read programmatically (Twilio webhook, or Google Messages web).

- **Existing implementations:** IBeam `GOOGLE_MSG` handler; Twilio patterns in the IBeam wiki; ib-gateway-service (deprecated path).
- **Cons:** needs one phone number per customer. ib-gateway-service's README says IBKR does not allow changing the second-factor phone number after account creation. Adds an SMS channel to secure. Does not scale to many customers.

### Option 6 — Manual push approval (not suitable)
A person approves the IB Key prompt. It needs no stored secret but cannot be unattended. Useful only as an attended fallback.

### Out of scope here — avoid 2FA at the gateway
OAuth 1.0a (requirement option D) removes the gateway and its login. It is tracked separately.

---

## 5. Comparison

| Criterion | 1. Secret in container | 2. Central TOTP service | 3. Vault fetch at start | 4. Launcher push | 5. SMS relay |
|---|---|---|---|---|---|
| Long-lived secret inside customer container | Yes | **No** | Yes (memory) | No (at login only) | No secret, but phone numbers |
| Fully unattended | Yes | Yes | Yes | Yes | Yes |
| Scales to many customers | Yes | Yes | Yes | Yes | Poor |
| New component to build | No | **Yes** | No | Partly | Yes |
| Single point of failure | No | **Yes** | No | Launcher | SMS provider |
| Central audit and rotation | Weak | **Strong** | Medium | Medium | Weak |
| Existing code to reuse | Many | Handler hook only | Handlers | One project | Examples |
| Fit with stated direction (pass dynamic TOTP) | Partial | **Direct** | Partial | Partial | No |

---

## 6. Proposed approach (for validation by the experiment)

**Target: Option 2, with Option 1 or 3 as the first working step.**

1. **Step 1, prove the login (Option 1 or 3):** in one test container, a custom handler generates the code from the secret and the login completes. This proves the code, the buffer and the IBKR account set-up work. It is the quickest path and uses existing handlers.
2. **Step 2, take the secret out of the container (Option 2):** replace the handler's code generation with a call to an internal TOTP service. The container sends its own identity. The service returns the current code only for that container's account.
3. **Reason for the order:** step 1 removes the IBKR-side unknowns first. Step 2 improves security without changing the login path.
4. **Decision rule:** if the security review accepts a per-container secret held in the platform secret store, Option 3 may be enough for the first release and Option 2 can follow. If the review says the long-lived secret must not be in customer containers, go straight to Option 2.

### 6.1 Flow (Option 2)

```mermaid
sequenceDiagram
    participant L as Launcher
    participant C as Customer container (login handler)
    participant B as IBKR login
    participant T as TOTP service
    participant V as Key Vault

    L->>C: Start container for customer X (account reference only)
    C->>B: Open login, submit username and password
    B-->>C: Ask for 2FA code
    C->>T: Request code (container identity, account reference)
    T->>T: Check identity matches account, apply rate limit
    T->>V: Read customer X secret (managed identity, cached in memory)
    V-->>T: Secret
    T-->>C: 6-digit code, valid at least 8 seconds
    C->>B: Submit code
    B-->>C: Login succeeds
    Note over C,T: Retries are capped. Codes and secrets are never logged.
```

### 6.2 Controls the design needs

| Area | Control |
|---|---|
| Secret storage | Secrets live in the vault only. Never in images, source, environment files or logs. Prefer secret files or platform secrets over plain environment variables. |
| Access | Each container can ask only for its own account's code. Service access is least-privilege. Every request is logged without the code. |
| Code quality | If the current code has less than 8 seconds left, wait for the next period before returning it. |
| Lock-out safety | Cap consecutive failed logins per account (IBeam: `IBEAM_MAX_FAILED_AUTH`; ib-gateway-service: `IB_AUTH_MAX_ATTEMPTS`). Alert when the cap is hit. Do not retry forever. |
| Clock | NTP time sync on every host and container. Alert on drift. |
| Account set-up | Exactly one second-factor method per account (Mobile Authenticator). Document the customer set-up steps. |
| Observability | Log request, account reference, outcome and latency. Never the secret or the code. |
| Weekly and daily re-login | Test that the handler and service work unattended through the daily restart and the weekly re-authentication. |
| Consent | Customer consent and credential-custody terms are in place before any real customer secret is used (requirement MT-N8). |

### 6.3 Illustrative handler (not tested)

Pattern based on IBeam's custom handler contract (`get_two_fa_code`). Names, URL and token handling are placeholders.

```python
# custom_two_fa_handler.py  (illustrative only)
import os, time, logging, requests

log = logging.getLogger("ibeam")
SERVICE_URL = os.environ["TOTP_SERVICE_URL"]          # internal URL, placeholder
ACCOUNT_REF = os.environ["ACCOUNT_REF"]               # opaque reference, not the IBKR username
TOKEN_FILE  = os.environ["TOTP_CLIENT_TOKEN_FILE"]    # mounted secret file, placeholder

class CustomTwoFaHandler:
    def get_two_fa_code(self, driver=None):
        token = open(TOKEN_FILE).read().strip()
        for attempt in range(3):
            try:
                r = requests.get(f"{SERVICE_URL}/totp/{ACCOUNT_REF}",
                                 headers={"Authorization": f"Bearer {token}"}, timeout=10)
                r.raise_for_status()
                code = r.json()["code"]               # 6 digits, at least 8 s of validity left
                return code if code.isdigit() and len(code) == 6 else None
            except Exception as exc:
                log.warning("TOTP request failed (attempt %s): %s", attempt + 1, type(exc).__name__)
                time.sleep(2)
        return None                                   # let the login fail fast, do not loop

    def __str__(self):
        return "CustomTwoFaHandler(totp-service)"
```

Service side (illustrative): `pyotp.TOTP(secret).now()` after the 8-second check, where `secret` is read from the vault and never logged.

---

## 7. Implementations and references

| Project / source | What it offers for this need | Notes |
|---|---|---|
| **IBeam** (Voyz/ibeam) and its [2FA wiki](https://github.com/Voyz/ibeam/wiki/Two-Factor-Authentication) | Container that keeps the Client Portal Gateway logged in. 2FA handlers: `PYOTP`, `GOOGLE_MSG`, `EXTERNAL_REQUEST`, `CUSTOM_HANDLER`. Built-in 8-second expiry buffer in the PyOTP handler. Failed-login cap. | Closest fit. `EXTERNAL_REQUEST` and `CUSTOM_HANDLER` are the hooks for Options 2 and 3. |
| [IBeam issue 279](https://github.com/Voyz/ibeam/issues/279) | A user report on the 8-second buffer, a sample custom TOTP handler, and a finding that an old bundled gateway build caused "no bridge" login failures until it was replaced. | Check the gateway build in our image. |
| **ibg-controller** ([repo](https://github.com/code-hustler-ft3d/ibg-controller)) | Headless IB Gateway (not Client Portal) in Docker. TOTP computed from `TWOFACTOR_CODE` or `TWOFACTOR_CODE_FILE` (a Docker secret). Back-off on lock-out, health endpoint, alert log tokens. | Targets the IB Gateway API, not the Client Portal REST gateway. Useful as a design reference. Its README states IBC was retired on 1 Sep 2026. Verify. |
| **ib-gateway-service** ([repo](https://github.com/michaeljherrmann/ib-gateway-service)) | Node service that launches and logs in to the Client Portal Gateway over HTTP, with TOTP secret passed in the request and not stored. Login attempt cap. | Basis for Option 4. Check maintenance and fit with our gateway version. |
| **IBC** upstream ([IbcAlpha/IBC](https://github.com/IbcAlpha/IBC)) and the [hartza-capital/IBC](https://github.com/hartza-capital/IBC) fork | Automates TWS and IB Gateway login. The fork adds TOTP generation from a base32 secret (`Ib2FA`). | For the TWS/IB Gateway route, not the Client Portal gateway. Upstream status and issue threads on TOTP are mixed. Verify before use. |
| **PyOTP** ([docs](https://pyauth.github.io/pyotp/)) | Python library that generates and verifies TOTP per RFC 6238. | Used by IBeam's handler. Our service would use it too. |
| **RFC 6238** (TOTP) and RFC 4226 (HOTP) | The algorithm: 30-second steps, HMAC-SHA1, 6 digits. | Explains the clock and window behaviour. |
| IBKR guides: [Activating a Mobile Authenticator App](https://ibkrguides.com/securelogin/sls/activate-mobile-authenticator-app.htm) and [Two-Factor Authentication Methods](https://ibkrguides.com/securelogin/sls/twofactorauth.htm) | Official steps for setting up the authenticator app, which is where the secret comes from. | Customer onboarding steps come from here. |
| Azure Container Apps: [Manage secrets](https://learn.microsoft.com/en-us/azure/container-apps/manage-secrets?tabs=azure-portal) | App-level secrets, referenced as environment variables, with Key Vault references through managed identity. | Applies if the target platform is Container Apps (decision N7 is still open). |

*Content was rephrased for compliance with licensing restrictions. Verify project licences and IBKR terms before embedding any tool.*

---

## 8. Experiment plan for the test container

Run on the provided test account, in its own container. Record results in the §12 progress log of the requirement draft.

| # | Test | Pass condition |
|---|---|---|
| 1 | Generate a code from the key and compare it with an authenticator app at the same moment | Codes match |
| 2 | Container login using a handler that generates the code (Option 1 or 3) | Login succeeds without a person |
| 3 | Login attempted when the current code has under 8 seconds left | Handler waits and login still succeeds |
| 4 | Wrong code or unreachable code source | Retries stop at the cap. No lock-out. An alert is raised |
| 5 | Clock offset on the container | Detected and reported, or login fails safely |
| 6 | Daily gateway restart and a forced re-login | Session recovers without a person |
| 7 | Replace code generation with a call to a TOTP service stub (Option 2) | Login succeeds. The container never sees the secret |
| 8 | Two containers, two accounts, started together | Each gets only its own code. No cross-account leakage |
| 9 | Inspect the container (`docker inspect`, logs, image layers) | Secret and codes are not visible |
| 10 | Service down | Login fails fast and visibly, with a retry plan |

---

## 9. Risks and open questions

| # | Risk or question | Mitigation or next step |
|---|---|---|
| 1 | IBKR does not officially support automated login. A change to the login page can break the handler. | Pin tool versions. Add login monitoring. Keep the OAuth 1.0a option under review. |
| 2 | A central TOTP service concentrates all secrets. | Hardening list in §6.2. Restrict network and identity access. Consider Option 3 first if the service cannot be hardened in time. |
| 3 | Account lock-out from repeated failures. | Cap retries per account. Alert. |
| 4 | Which login driver does today's container use (IBeam, a custom cron script, or another)? Dinesh mentioned a login cron script. | Confirm, then choose the handler hook accordingly. |
| 5 | The gateway build bundled in the image may be out of date. | Check the build and the "no bridge" symptom described in IBeam issue 279. |
| 6 | Licences of IBeam and any other reused tool. | Review before embedding. |
| 7 | Customers may have more than one second-factor method on the account. | Onboarding rule: one method only (Mobile Authenticator). |
| 8 | Customer consent and custody of the secret. | Covered by MT-N8, the NDA and commercial terms, before any real customer is enabled. |
| 9 | Platform choice (Container Apps or VM) changes how secrets are injected. | Follow decision N7. |
| 10 | How is the weekly re-authentication handled operationally? | Test per §8 row 6. Add a scheduled check and alert. |

---

## 10. Next steps

1. Bobby runs tests 1 to 4 and 6 on the test container, then reports back.
2. Confirm the current login driver and gateway build (risks 4 and 5).
3. Build a stub TOTP service and run tests 7 to 10.
4. Review the result with the security expectations in the NDA discussion, then pick Option 2 or Option 3 for the first release.
5. Update `Requirement-Multi-User-Multi-Tenancy-DRAFT.md` (MT-F2, MT-N2, MT-N4) and the container approach document with the decision.
