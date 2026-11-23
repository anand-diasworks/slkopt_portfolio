# Minutes of Meeting

**Subject:** General Updates, IBKR Integration Debugging & Scoring Algorithm KT
**Date:** 26 October 2026
**Duration:** ~2 hours

## Attendees
- Anand Vardhan
- Vardhan
- Dinesh Vemana
- Shekar
- Prakyath AS (note-taker)
- Chandu (partial / left during the call)
- Referenced but not primary speakers: Bhargav, Prasanna, Prakyath (scoring work)

## Context / Purpose
Working session to walk through the IBKR integration behavior observed during live testing (alerts, entries, exits, payloads, webhook triggers), reconcile it against the Sleekoptions website and database, and align on next steps for both the IBKR integration and the parallel scoring (sentiment analysis) layer.

---

## Discussion Summary

### 1. Entry vs. Exit confusion (Dell / DELL case)
- A Dell position appeared as an **entry** in the IBKR website/logs on 23rd, but the corresponding alert was **not** found in the MTJS alert table.
- Comparison with the other provider (TradersPost) webhook logs showed the same alert was actually a **SELL (exit)**, not a buy.
- Conclusion: the IBKR code likely **misread the Dell exit as an entry**. Root cause to be investigated in the IBKR webhook entry/exit determination logic.
- Dell's last genuine entry on Sleekoptions was **15th October**; nothing on 21st or 23rd on the website.

### 2. Website (UI) behavior — entries vs. exits
- The Sleekoptions website is **ordered/grouped by entry (buy)**. You can only search for entries; exits/sell records are shown on the **same row** as the entry, not independently searchable.
- The "Alert posted on" filter shows only alerts **bought** on that day, not exits of previously-bought positions.
- To look up a sell/exit independently, query the **database** directly.
- Webhook trigger fires on **insert** into the MTJS alert table; it will not trigger for alerts inserted before the current day.

### 3. Quantity / multiple-entries observation
- Webhook enters in **multiples of three** by default; single-quantity (qty 1) entries are not a valid option, which was a quick tell that a row was an exit, not an entry.
- IBKR showed 3 rows of qty 1 each (bought) at the same price (~1940 for Dell; 2.75 x3 = 8.25 for TMUS). This appears to be IBKR's **data representation** (splitting fills) rather than three separate orders; fee differences (0.77 / 0.36 / 0.44 etc.) also observed. Dinesh to confirm why one buy of qty 3 renders as three entries.

### 4. "Buy" happening for what should be a "Sell" (DELL/TMUS)
- In Dinesh's logs the action came through as **buy** when it should have been a **sell/exit**.
- Raw payload from DB showed **alert type = entry**, which is why the buy was triggered.
- Theory (Vardhan): brokerage semantics — a **call entry = buy**, call exit = sell; **put entry = sell**, put exit = buy. The 455 puts case may have been entered as sell / exited as buy. To be verified against IBKR API documentation (Shekar to share the "placing orders" docs link).
- Dinesh to re-check the buy/entry filter logic in his code.

### 5. The 21st vs 23rd mismatch (alert seeping through)
- A Dell alert was created on **21st October** but appeared/triggered on **23rd**, and is **not** visible on the Sleekoptions UI.
- Likely cause: alert was pushed to the DB queue on 21st, but either the **database was down** or the **reader was down**, so it was read/processed late (on 23rd).
- Two distinct issues identified:
  1. **21-23 timing mismatch** — treated as an **infrastructure failure / low priority**.
  2. **UI vs. webhook filtering mismatch** — an alert not shown on the UI is still being sent to the webhook. This is **higher priority**. The UI filtering (stored procedure behind the `option alerts` endpoint) must match the webhook/DB trigger payload filtering.
- **Baseline / source of truth:** anything acted upon by the system should be visible on the UI.

### 6. Account matching on exit
- When processing an exit (sell), the system must also match the **account** of the corresponding buy/entry. A sell cannot execute without a corresponding buy/held position in the same account. To be added as a verification step.

### 7. Payload build / trigger walkthrough (for Dinesh)
- **Entries:** `SO alerts` (MTJS alert) table — trigger fires **after insert**, builds the JSON payload, publishes to the webhook/reader.
- **Exits:** `MTJ alert exits` table — has its own triggers (one **send** for first/only exit — exit 1 or exit 3; **update** for subsequent exits). Same mechanism: go through the trigger, build the body, send.
- Exit alerts are keyed by **alert ID** (foreign key to the MTJS alert table). Dip alerts carry a **parent ID** = base alert ID; exits map directly to the base alert.
- Payload is **not** stored separately in a table/logs; the raw payload can be inspected from the webhook log / DB row.
- Routing logic exists via a **config** defining symbols, contract type (calls/puts) and risk levels; filtering by symbol and option type is already handled in code.

### 8. Scoring / Sentiment Analysis layer (parallel track)
- Current state: a **FastAPI** app exists locally (in the dev instance under `documents/sentiment analysis`), with an exported **model.pkl**. It was coded by a previous developer but **not fully integrated/tested or deployed**.
- Plan: deploy FastAPI (likely as an **Azure function**), then populate a **score column** in the DB; call the scoring at the appropriate point in the API code.
- Use the **existing model** to reach a **prototype/baseline** first; improve the model later if needed.
- **Prakyath** will own deployment + model work — take over the code, integrate, deploy and test with more data. Anand to coordinate and complete file/code sharing/access.

### 9. Multi-account testing
- Bhargav provided one more account. Decision: **continue with a single account** for now; move to **multi-account** only after single-account testing works (multi-account needs an additional gateway per account).

### 10. Meeting cadence
- No meetings on Vardhan's Friday/Saturday (team's Saturday/Sunday).
- Vardhan unavailable Tuesdays and Thursdays (his time).
- **Agreed cadence:** Monday, Tuesday, Thursday (India time). Team to ping Vardhan when needed; otherwise coordinate over chat.
- Clarified there was **no blocker** from Vardhan's side; earlier confusion was due to discussing IBKR and scoring in parallel and losing analysis time on Saturday.

---

## Action Items

| # | Action Item | Owner | Priority | Notes |
|---|-------------|-------|----------|-------|
| 1 | Investigate how **entry vs. exit** is determined in the IBKR webhook logic (Dell exit was misread as an entry). | Dinesh | High | Root-cause the buy/entry classification. |
| 2 | Re-check the **buy/entry filter (biologic) code** — why a sell/exit came through as a buy; raw payload shows `alert type = entry`. | Dinesh | High | Fix and log the issue if found on his side. |
| 3 | Verify the **UI vs. webhook filtering mismatch**: alerts not shown on the Sleekoptions UI are still sent to the webhook. Compare the stored procedure behind the `option alerts` endpoint with the DB payload trigger filtering logic so both match. | Dinesh | High | Start from the website → inspect network → find endpoint → stored procedure (dynamic filter building). |
| 4 | Add **account matching** when processing an exit — confirm a corresponding buy/held position exists in the **same account** before selling. | Dinesh | Medium | "No sell without a corresponding buy in the same account." |
| 5 | Confirm why a single **buy of qty 3** renders as **three separate entries** in IBKR (and fee differences across fills). | Dinesh | Medium | Likely IBKR fill-splitting; verify. |
| 6 | Investigate the **21st→23rd mismatch** (alert queued 21st, processed 23rd). Check if DB/reader was down on 21st and whether the trigger checks alert status before pushing. | Dinesh / Vardhan | Low | Treated as infrastructure failure. Vardhan to verify DB shutdown on that day. |
| 7 | Verify **entry vs. exit against IBKR API docs** (call/put buy-sell semantics: call entry=buy, put entry=sell, etc.). | Dinesh / Shekar | Medium | Shekar to share IBKR "placing orders / requesting portfolio data" documentation link. |
| 8 | Add an **option symbol column** to the IBKR webhook log table (data sourced from Sleekoptions alerts). | Dev team (Anand's team) | Medium | Parked — determine data source; revisit. |
| 9 | Minor **UI change**: display **both exit types** (calls base alert + puts second alert) on the website — split into two rows; back-end data exists, front-end not rendering. | Dev team | Low | "Paper-cut" UI improvement; good for ramp-up/system understanding. |
| 10 | **Scoring layer:** plan deployment of the existing FastAPI (likely as an **Azure function**). | Prakyath | High | Previous developer's intended plan; confirm feasibility. |
| 11 | **Scoring layer:** identify how the **score is stored** (DB column) and **where it is called** in the API code; integrate and test the existing model to reach a prototype baseline. | Prakyath | High | Use existing `model.pkl`; improve model later if needed. |
| 12 | Complete **code/file sharing and dev-instance access** so the scoring work can be handed over and continued. | Anand (coordinate), Vardhan (share model/FastAPI files) | High | Model file + FastAPI code are in dev instance (`documents/sentiment analysis`). |
| 13 | Continue IBKR testing with a **single account** for now; build **multi-account** support (extra gateway per account) only after single-account works. | Dinesh | Medium | Second account (from Bhargav) held for later. |
| 14 | Set recurring meetings on **Monday, Tuesday, Thursday (India time)**; ping Vardhan when needed. | Anand / Dinesh / Prasanna | — | Vardhan unavailable Tue & Thu his time; no Fri/Sat (his) meetings. |

---

## Decisions
- **Source of truth:** anything acted upon by the system must be visible on the Sleekoptions UI.
- **Priority order:** UI-vs-webhook filtering mismatch (high) over the 21-23 timing/infra issue (low).
- **Scoring approach:** ship a prototype with the existing model first; iterate on model quality afterwards.
- **Testing scope:** single account first, multi-account later.
- **Meeting cadence:** Monday, Tuesday, Thursday (India time).

## Parked / Open Questions
- Exact IBKR API semantics for call/put buy vs. sell (pending docs).
- Why qty-3 buy renders as three entries with differing fees.
- Whether the DB/reader outage on 21st caused the late trigger.
- Option symbol column data source for the IBKR webhook log table.
