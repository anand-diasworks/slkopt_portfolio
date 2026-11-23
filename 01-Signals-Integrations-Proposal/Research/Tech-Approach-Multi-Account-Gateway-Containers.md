# Technical Approach — Multi-Account IBKR Gateway (Container-per-Customer)

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Prepared by:** Dias.Works
**As of:** 29 October 2026
**Status:** Research / design proposal for scaling the gateway from 1 account to many.

> **Purpose:** Describe how to move from today's single-account Docker IBKR Gateway to a **multi-account** model where each customer runs in its **own auto-launched container** (Cust001 → container 001, Cust002 → container 002, …), with the webhook routing each alert to the right container.

---

## 1. Current state (As-Is)

- **One Docker container** running the **IBKR Client Portal Gateway**, supporting **a single customer account**.
- The webhook reader maps each alert → IBKR order and posts to the gateway's Web API (`https://host:500X/v1/api`).
- Account→session info is held in `gateway_sessions` (accountId → gateway URL); auth via headless auto-login; session validity auto-checked (~30 min) with re-auth.

**Limitation:** One gateway instance = one authenticated IBKR session = effectively one account. IBKR's Client Portal Gateway is **single-session per instance**, so multiple customers cannot safely share one container (credentials and session state would collide).

---

## 2. Target state (To-Be)

- **One container per customer account.** Each container runs its own IBKR Gateway instance with that customer's credentials and its own authenticated session.
- **Auto-launching:** a container is started (and, when idle/closed, stopped) **per customer** on demand — Cust001 → `ibkr-gw-cust001`, Cust002 → `ibkr-gw-cust002`, etc.
- Each container is reachable on its **own port / internal DNS name**; the mapping `accountId → container endpoint` is held in the DB (extend `gateway_sessions`).
- The **webhook routes each alert by `accountId`** to the matching container's Web API.

```
                         ┌─────────────────────────────────────────────┐
  Alerts (prod DB) ──▶   │  Webhook Router                             │
                         │  (reads alert, resolves accountId →          │
                         │   container endpoint from gateway_sessions)  │
                         └───────┬───────────────┬───────────────┬──────┘
                                 │               │               │
                        ┌────────▼──────┐ ┌──────▼────────┐ ┌────▼──────────┐
                        │ ibkr-gw-      │ │ ibkr-gw-      │ │ ibkr-gw-      │
                        │  cust001      │ │  cust002      │ │  cust003 …    │
                        │ (port 5001)   │ │ (port 5002)   │ │ (port 5003)   │
                        │ session: C001 │ │ session: C002 │ │ session: C003 │
                        └───────┬───────┘ └──────┬────────┘ └────┬──────────┘
                                │                │               │
                                ▼                ▼               ▼
                                        IBKR Client Portal (per account)
```

---

## 3. Key design decisions

### 3.1 Isolation model — container per account (recommended)
- **Why:** The Client Portal Gateway holds one session; isolation prevents credential/session collision and cross-account order leakage (a stated test risk). It also contains blast radius — one customer's gateway crash/re-auth doesn't affect others.
- **Trade-off:** More containers = more memory/CPU and more sessions to keep authenticated. Acceptable for the current small customer count; revisit if it grows large.

### 3.2 Orchestration — how containers are launched
Options, simplest → most scalable:

| Option | What it is | Fit |
|--------|-----------|-----|
| **A. Docker Compose + scale** | Pre-declared services per customer, or a templated service | Fine for a *known, small* set of customers; manual-ish |
| **B. Docker SDK / API, app-driven** | The router (or a small "launcher" service) calls the Docker Engine API to **start a container on demand** for an accountId, injecting that customer's env (creds ref, port) | **Recommended now** — matches "auto-launch per customer"; moderate effort; works on the existing Dev VM |
| **C. Kubernetes (Deployment/StatefulSet per account or an operator)** | Full orchestration, self-healing, autoscale | Future / if customer count or SLA grows; heavier to run |

**Recommendation:** **Option B** for the next phase (on-demand launch via the Docker API from a launcher service), with a path to **Option C** later if scale demands it.

### 3.3 Port / addressing
- Each container maps to a distinct host port (5001, 5002, …) **or** is addressed by container DNS name on a shared Docker network (preferred — avoids host-port sprawl).
- `gateway_sessions` extended to store: `accountId`, `containerName`, `endpoint` (url:port or dns), `status`, `lastAuthAt`.

### 3.4 Lifecycle & auto-launch logic
```
On alert for accountId X:
  1. Look up X in gateway_sessions.
  2. If a healthy container+session exists  → route alert to its endpoint.
  3. Else → launcher starts container ibkr-gw-<X> with X's env,
            waits for gateway health + auto-login success,
            records endpoint+status in gateway_sessions,
            then routes the alert.
  4. Idle containers may be stopped after a configurable TTL to save resources
     (re-launched on the next alert).
```

### 3.5 Credentials & secrets
- **Do not bake credentials into images.** Inject per-customer credentials at launch from a secret store / env (aligns with the "move secrets to DB/ENV" good practice and NDA security expectations — MFA, encryption, credential rotation).
- One secret scope per customer; least-privilege; rotate on schedule.

### 3.6 Health, session & recovery
- Per-container **health check** (gateway up + `iserver/auth/status` authenticated).
- **Auto re-auth** per container (~30-min validity check) — unchanged logic, now per instance.
- Router treats an unhealthy/unauthenticated container as "not ready" → triggers (re)launch/re-auth before routing; market-closed orders still handled by the existing reconcile path.

### 3.7 Observability
- **Per-customer logs** (container name in every log line) so reconciliation is unambiguous (addresses the Dev-vs-Prod "which reader/session" confusion seen on 26-Oct).
- Central aggregation (e.g. mount logs to a shared volume or ship to a log sink); per-account daily report.

---

## 4. Phased implementation

| Phase | Scope | Outcome |
|-------|-------|---------|
| **P0 — Parameterise the image** | Make the existing gateway image take accountId/creds/port as env; no hard-coded account | One image, many configs |
| **P1 — DB model** | Extend `gateway_sessions` with container name/endpoint/status; router resolves endpoint by accountId | Routing by account, not by fixed URL |
| **P2 — Launcher service** | Small service using the Docker API to start/stop/health-check containers on demand | Auto-launch per customer (Option B) |
| **P3 — Router integration** | Webhook routes each alert to the resolved container; (re)launch if absent | End-to-end multi-account on Dev |
| **P4 — Isolation & soak test** | 2–3 customer paper accounts in parallel; prove no cross-account leakage; session stability | Validated for the test plan's Cycle B3 |
| **P5 — Resource & lifecycle** | Idle-TTL stop/restart, limits (CPU/mem per container), restart policy | Resource-efficient steady state |
| **P6 — (Future) K8s** | Migrate to Kubernetes if customer count/SLA grows | Self-healing, autoscale |

---

## 5. Dependencies

- Docker Engine API access on the host (for the launcher) and a shared Docker network.
- Per-customer **IBKR credentials** available via a secret store / env (not in images).
- `gateway_sessions` schema change (container/endpoint/status columns).
- Sufficient **host resources** (RAM/CPU) for N concurrent gateway containers; sizing per expected concurrent customers.
- Headless auto-login works per container (same mechanism, parameterised).
- Alignment with NDA security requirements (MFA for privileged access, encryption, credential rotation, access logging).

---

## 6. Risks & mitigations

| # | Risk | Mitigation |
|---|------|-----------|
| T1 | **Resource exhaustion** as containers multiply | Per-container CPU/mem limits; idle-TTL stop; monitor host; cap concurrent containers; plan K8s if growth |
| T2 | **Session/credential leakage** across customers | One container+session per account; secrets injected per launch; no shared creds; isolation soak test (P4) |
| T3 | **Port sprawl / collisions** | Prefer container DNS on a shared network; or a managed port range in the DB |
| T4 | **Cold-start latency** (launch + auto-login) delays first order | Pre-warm active customers; keep container up during market hours; health-gate routing with a short retry |
| T5 | **Orphaned/zombie containers** | Launcher reconciles desired vs running state; restart policy; cleanup job |
| T6 | **IBKR rate/session limits** per account | Respect per-account limits; backoff; the existing reconcile path for deferred fills |
| T7 | **Secret sprawl** across many customers | Central secret store, scoped per customer, rotation schedule |
| T8 | **Single host = single point of failure** | Document DR; path to multi-host/K8s (P6); restart policy + health checks in the interim |

---

## 7. Open questions to confirm

- Expected **number of concurrent customers** (drives host sizing and the Option B→C decision).
- Secret store choice (DB/ENV now vs a dedicated vault).
- Idle-TTL policy — keep containers warm all market hours, or stop aggressively to save resources?
- Addressing: host ports vs internal DNS on a shared Docker network.
- Whether production will stay single-host (Dev VM / ACI) initially or move to an orchestrated cluster.

---

## 8. Summary

Move from **one shared gateway** to **one auto-launched container per customer**, routed by `accountId`. Recommended next step is an **app-driven launcher using the Docker API (Option B)** plus a `gateway_sessions` schema extension, validated by the **isolation soak test (P4)** that feeds the Progressive Test cycle (Cycle B3) in the paper-trading test plan. Kubernetes is the future path if customer count or SLA grows.

---

*Prepared by Dias.Works as a research/design proposal. Ties to the paper-trading test plan (`Testing/Test-Plan-Paper-Trading-Progression.md`). Figures and phases are indicative pending the open questions in §7.*
