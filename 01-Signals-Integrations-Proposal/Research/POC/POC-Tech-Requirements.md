# POC — Technical Requirements (Short)

**Project:** Signals Integration (`#SignalsIntegration`)
**Type:** Throwaway probe — curl / PowerShell, no production code
**Companion:** `POC-Requirements-Context.md` (why), `POC-Questions.md` (gaps & client questions)
**Date:** 8 September 2026
**Status:** Draft

---

## 1. Objective

Using only the available alert sample and current IBKR paper-account access, drive the IBKR Client Portal Web API to:

1. Pull a **market-data snapshot** for the instruments in the sample alerts.
2. Attempt an **order** with the data we have and **document the outcome** (expected: rejection/failure).

No DataMapper, no persistence, no reusable components. Evidence is the output.

---

## 2. Stack & Tooling

| Item | Choice | Note |
|------|--------|------|
| Transport | **curl** (via PowerShell scripts) | Reuse `Research/probe-scripts/*.ps1`. PowerShell 5.1 `Invoke-RestMethod` is unusable (TLS 1.3 gap) — use `curl.exe`. |
| API | IBKR **Client Portal Web API** | Local Client Portal **Gateway** (Java), base URL `https://localhost:5000/v1/api`. |
| Auth | Manual browser login to the Gateway | One-time, cannot be automated (IBKR-mandated). |
| Account | Paper account `DUR996658` | `isPaper:true`; INR-funded, USD blocked. |
| Evidence | Raw response capture | Save each response body under `Research/POC/` (e.g. `*-output.txt`), mirroring existing probe outputs. |

> **Not used:** .NET/C#. No .NET environment is running yet, and the client's target .NET version is unknown — both are client-facing questions, not POC blockers.

---

## 3. Prerequisites

1. Client Portal Gateway running locally.
2. Manual browser login completed (session authenticated).
3. `curl.exe` available (Windows).
4. POST requests must send a body (even `{}`) so `Content-Length` is set — otherwise HTTP 411 from the gateway front-end.

---

## 4. Probe Sequence

### 4.1 Session check
| Step | Method | Endpoint | Expect |
|------|--------|----------|--------|
| 1 | GET | `/tickle` | Session live |
| 2 | GET | `/iserver/auth/status` | `authenticated:true` |
| 3 | GET | `/iserver/accounts` | Returns `DUR996658` |

### 4.2 Contract resolution (per alert instrument)
| Step | Method | Endpoint | Expect |
|------|--------|----------|--------|
| 4 | GET | `/iserver/secdef/search?symbol={SYMBOL}` | Resolve `conid`; filter by exchange + secType. |

Instruments from the sample: **SYF, HOOD, CCJ, ENPH** (all options in the sample; the underlying resolves via search — option-contract resolution itself is design-phase, not attempted here).

### 4.3 Market-data snapshot (the "snapshot for open/close info")
| Step | Method | Endpoint | Expect |
|------|--------|----------|--------|
| 5 | GET | `/iserver/marketdata/snapshot?conids={conid}&fields={fields}` | Snapshot quote fields (e.g. last/open/close/bid/ask) for the resolved instrument. |

> Snapshot may require a prior `secdef/search` / market-data subscription and may be limited on a paper/trial account — **record whatever is returned, including limitations.** The exact `fields` codes to request are confirmed live against the API (captured as a question if ambiguous).

### 4.4 Order attempt (pursue a fill; document the outcome either way)

**Preference order — aim for a positive result first; the negative is only the fallback:**

1. **Positive fill (preferred, if achievable):** the paper account holds **INR 1,000,000**, so a **same-currency INR instrument** (NSE/BSE stock, e.g. INFY/RELIANCE) can be bought with real buying power. This should **fill** and exercise the full submit → reply-confirm → status chain. It proves order **mechanics** end-to-end (not the USD trading domain — that needs a provisioned USD account, see `POC-Questions.md` B3).
2. **Negative (fallback only, if no positive is achievable):** attempt a **USD instrument** (e.g. AAPL) — expected **rejection/failure** (no USD buying power; Forex blocked). Document as proof-of-need for a valid USD dev/test account.

| Step | Method | Endpoint | Expect |
|------|--------|----------|--------|
| 6 | POST | `/iserver/account/{accountId}/orders` | Submit a minimal order with hand-built body (below). |
| 7 | POST | `/iserver/reply/{replyId}` | Confirm any warning/question prompt; repeat until accepted/rejected. |
| 8 | GET | `/iserver/account/orders` | Record final status (filled / rejected / working). |

**Hand-built minimal order body** (values chosen manually for the probe — *not* mapped from the alert; mapping is design-phase):
```json
{
  "orders": [
    {
      "conid": 0,
      "orderType": "MKT",
      "side": "BUY",
      "quantity": 1,
      "tif": "DAY",
      "cOID": "poc-probe-001"
    }
  ]
}
```
> `conid` is replaced with the resolved value: an **INR instrument** for the preferred positive path, or a **USD instrument** (AAPL) for the fallback negative. Quantity kept at **1** (minimal). One order per run only.

> **Note on the instrument used:** an INR fill proves *mechanics* only, not the SleekOptions USD trading domain. It is the fallback way to get a positive result on the account we have today; the representative USD→USD fill still requires a provisioned USD paper account (B3).

---

## 5. What to Capture (per call)

- HTTP status (200 / 4xx / 5xx).
- Full response body (paste JSON into the corresponding `*-output.txt`).
- For steps 6–8: fill / reply-prompt / error — and any `order_id` / `cOID` echoed.
- Any pacing/throttle signal (HTTP 429 or pacing message) → **stop** if seen.

---

## 6. Expected Result & Interpretation

- **Order (preferred):** a **positive fill via an INR instrument** is achievable on the current account (INR buying power, same-currency) and is worth capturing — it proves the full submit → reply-confirm → filled-status chain and the P&L/position payload shape. Pursue this first.
- **Order (fallback):** if a positive fill is not achievable, a **USD order** is expected to be **rejected/failed** (no USD buying power; Forex blocked). This negative still proves the request format is understood and **justifies a valid USD dev/test account**.
- **Snapshot:** may return data or a subscription/permission limitation — either outcome is a documented finding.
- **Feasibility:** request/response mechanics are already proven (per `IBKR-Raw-Research-Order-Request.md`); this POC re-confirms with the alert instruments, captures the snapshot path, and — where achievable — a positive fill.

---

## 7. Safety Guardrails

- Paper account only; single minimal order (quantity 1) per run; no rapid-fire.
- Pursuing a fill is fine (reply-confirm prompts may be answered until accepted/rejected), but keep it to one order per run.
- No rate-limit/burst testing (deferred).
- Stop on any pacing/abuse signal and record it.
- A filled paper order is acceptable and useful; the negative outcome is the fallback, not the objective.

---

## 8. Explicitly Out of Scope

- DataMapper / alert→order transform (design-phase).
- Option-contract resolution chain (`secdef/strikes` → `secdef/info`).
- Straddle fan-out, staged-exit state, position tracking.
- Persistence, logging framework, retries, idempotency.
- Representative **USD→USD** happy-path fill (blocked by account funding — needs a provisioned USD account, B3). *An INR-instrument fill (mechanics only) is in scope where achievable — see §4.4.*

---

## 9. Artifacts Produced

| Artifact | Location |
|----------|----------|
| Probe scripts (reused/adapted) | `Research/probe-scripts/` |
| Captured responses | `Research/POC/*-output.txt` |
| Findings summary | appended to this folder or the raw-research log |
| Open questions | `POC-Questions.md` |
