# POC — Requirements & Context

**Project:** Signals Integration (`#SignalsIntegration`)
**Type:** Throwaway proof-of-concept (research spike) — not production code
**Purpose:** Input to the paid **Discovery** phase; de-risks the IBKR integration before build
**Working folder:** `Signals-Integrations-Proposal/Research/POC`
**Date:** 8 September 2026
**Status:** Draft

---

## 1. Why This POC Exists

This is a **deliberately disposable** spike. The goal is to prove — using **only the data and access we have today** — that we can deep-dive the IBKR probe end-to-end and produce evidence for the Discovery phase. It is **not** an attempt to build the DataMapper, the ingest pipeline, or a working auto-trader.

What we are proving:

1. We can take the **available sample alert data** (with its known gaps) and reason about what an IBKR order needs.
2. We can pull a **market-data snapshot** for the instruments referenced in the alerts.
3. We can **fire an order** against the IBKR paper account and **document the outcome**. We **aim for a positive fill where achievable** (via a same-currency INR instrument the account can fund); a rejection/failure is the acceptable **fallback** only if a positive result is not achievable.

The value is the **documented evidence**: what works, what is blocked, and what we still need. That evidence feeds directly into Discovery scoping and the client-facing questions.

> **Explicitly out of scope:** any DataMapper transform implementation. Alert → IBKR order-body mapping is **design-phase work**. Every mapping gap surfaced here is recorded as a question in `POC-Questions.md`, not built.

---

## 2. What We Have Today (Available Inputs)

| Input | Source | State / caveats |
|-------|--------|-----------------|
| **Sample alert structure** | `Research/data/Alert.JSon` | 5 alert shapes (entries, straddle, dip, staged exits). Compiled internally from client-shared samples — **may not be valid/complete**; known gaps (see §4). |
| **IBKR paper account** | `Research/ibkr-test-ac.txt` (acct `DUR996658`) | **Trial; effectively expired for our use** — funded in INR 1,000,000, USD balance −3,197, Forex conversion **blocked** (no trading permission). Proves the *need* for a valid dev/test account. |
| **Proven probe mechanics** | `Research/IBKR-Raw-Research-Order-Request.md` | Auth → resolve conid → submit order → status **already validated**. Scenario 2 (insufficient-funds rejection) observed. |
| **Probe tooling** | `Research/probe-scripts/*.ps1`, `Research/postman/` | curl-based PowerShell scripts + Postman collection, reusable as-is. |
| **IBKR API selection** | `Research/IBKR-Trigger-Research.md` | Client Portal Web API via local Gateway (REST) is the chosen path for the spike. |

---

## 3. Constraints & Ground Rules

- **Data-only:** we work strictly with the alert sample and current account access. No client-provided ingest schema, no funded USD account, no sizing/policy rules.
- **Throwaway:** no production quality bar — no persistence, no error framework, no reusability requirement. Scripts are evidence, not deliverables.
- **curl / PowerShell** is the POC stack. We do **not** have a .NET environment running yet, and the client's target .NET version is unknown (both captured as questions).
- **Paper account only.** All order attempts run against the IBKR **paper** account (`isPaper:true`).
- **Do no harm to the account.** Order attempts must be **minimal and rate-limited** to avoid any risk of IBKR flagging/blacklisting the account (see §5). We are proving we can deep-dive the probe, not stress-testing IBKR.

---

## 4. Known Alert Data Gaps (context only — full list as questions)

The sample alert is a *trading intent*, not an order. It is missing fields IBKR requires, and has at least one data-integrity conflict. Summarised here for context; each is raised as a question in `POC-Questions.md`.

- **Missing for a valid order:** quantity/position size, side (BUY/SELL), order type (MKT/LMT), tif, the specific option `conid`, account.
- **Schema/quality:** entries use free-text `strikeDesc`; exits use a discrete `strikePrice` — two shapes. The option **right conflicts** in some records (`optionType:"Calls"` vs a trailing `P` in `strikeDesc`).
- **Structure:** straddles fan out to two legs; exits are staged (`exit1/2/3`) and need prior position state.

> Reference: `Research/Alert-to-IBKR-Mapping-Analysis.md` (full field-by-field analysis and confidence scoring).

---

## 5. Safety Caveat (Order Attempts)

The POC fires a real order at the paper account to demonstrate we can drive the probe deeply. We **pursue a positive fill where achievable** (same-currency INR instrument) and fall back to documenting a **negative** (USD order rejection) only if a positive is not achievable. To keep this safe:

- **Paper account only**, single minimal order (quantity 1) per run, no rapid-fire loops.
- **No burst/rate-limit testing** in this POC (deferred). Reply-confirm prompts may be answered until the order is accepted/rejected.
- Goal is a **documented outcome** — a filled paper order is welcome; a rejection is the fallback.
- If any response hints at pacing/abuse throttling, **stop** and record it.

---

## 6. What "Done" Looks Like

The POC is complete when we have documented, with evidence:

1. **Market-data snapshot** captured for the alert instruments (or the exact reason it could not be).
2. **Order attempt outcome** recorded with the raw response — a **positive fill** (via INR instrument) where achievable, otherwise a documented **rejection/failure** on the current account.
3. A clear, evidence-backed statement of **what is proven** vs **what is blocked and why**, feeding Discovery.
4. All mapping/data/stack gaps captured as questions in `POC-Questions.md`.

> Success is a clean, honest evidence trail. A **filled paper order is a bonus** where achievable (proves mechanics end-to-end); where it is not, the evidence itself proves that a properly provisioned USD dev/test account is required to go further.

---

## 7. Relationship to Discovery / Build

This POC produces **inputs to the paid Discovery phase**. It does not commit design decisions. Specifically it hands Discovery:

- Confirmed probe mechanics and the current-account limitations.
- The concrete list of alert-data gaps to resolve with the client SME.
- The client-facing questions (ingest schema, sizing/side/order-type policy, .NET target version, test-account provisioning) needed before build.

See `POC-Tech-Requirements.md` for the technical shape of the spike and `POC-Questions.md` for the open items.
