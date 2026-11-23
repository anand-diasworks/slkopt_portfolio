# KT Documentation: SO Web API, Option Alerts Flow, and Pre-Market Movers Recap

**Context:** #ProdSupport
**Source:** KT transition call of 18 Nov 2026, presented by Vardhan (Sleek Options). Transcript: `KT/Sleek Options - KT_ Transition Call11182026.vtt`.
**Related:** `KT-Documentation-Batch-Jobs-and-PreMarket-Movers-17Nov2026.md` (previous session).
**Status:** INTERNAL. Built only from what was said and shown in this one session. Items the transcript did not make clear are marked **(confirm)**.
**Review status:** Pending team review.

**Naming:** "SO Website" means the Sleek Options Website. "SO Web API" is the API behind it.

This document is a reference for supporting the platform. Vardhan described the session as high level, and the stored procedure walk-through was read aloud from the code as he went, so some details below are paraphrased from that.

---

## 1. Session Summary

| Topic | Result |
|---|---|
| Pre-market movers recap | Page loads again after the manual delete from 17 Nov. Purpose and daily-cleanup need confirmed. |
| SO Web API overview | Main alerts API (`Get Option Alerts`), the other APIs in the controller, and the common request flow. |
| Stored procedure walk-through | The alerts stored procedure builds its SQL on the fly. Walk-through of the main stages. |
| Open design points | Hard-coded user ID, deletes inside read calls, UI versus webhook alert mismatch. |
| Next step | Dinesh reviews and brings questions. The next session starts with a 10 to 15 minute continuation, then moves to a new topic. |

**Transcript gap:** the recording has almost no speech between about 00:12 and 00:16. That is where the search filter demo on the SO Website was happening, so the filter details in section 3.2 are partial.

---

## 2. Pre-Market Movers Recap

### 2.1 What the page shows
- Path on the SO Website: Sleek Options menu in the navigation bar, then Pre-Market Movers. Confirmed working in the demo by Mutyalarao (Bobby).
- Each row shows the symbol, previous closing price, pre-market price, the change, and the volume. Green rows are positive changes and red rows are negative changes compared with the previous day.
- It shows only **today's** data. Users who want history use other sources.

### 2.2 Purpose
- Only a few selected symbols can be traded before the market opens. Their moves give an indicator of which symbols are going up or down, so traders can place option orders accordingly when the market opens.
- The page is **for user education**. It has no direct effect on alerts. Vardhan said the alerts may already take pre-market data into account internally **(confirm)**.
- Before automated trading existed, users saw an alert and placed the order by hand. This page helped them decide.

### 2.3 Why a scheduled cleanup is needed
- The page loaded again after the manual delete (which took about 10 to 15 minutes, after the table reached roughly 4.5 million rows).
- The delete only runs when someone opens the page. If nobody opens it the next day, nothing is deleted and the rows build up again. The failure on 17 Nov will repeat.
- The fix is a scheduled database job (see the 17 Nov document, section 3.4). It is still not built.

---

## 3. SO Web API: Option Alerts

### 3.1 APIs in the alerts controller

Vardhan first said there is only one alerts API. Dinesh pointed to the controller, which has about five. Vardhan then listed:

| API | Used for | Login needed |
|---|---|---|
| `Get Option Alerts` | The main alerts table on the SO Website. Used when the user picks an expiry date or an "alert posted on" date. | Yes |
| `Get Alert History` | Historical alerts for a symbol. **Not shown on the SO Website.** Meant for third-party consumers. | Not stated |
| `Get Top 10 Alerts` | The home page table, before login. Shows the top 10 alerts of the last trading week, ordered by expiry. | No |
| Past performance of alerts | Home page. User types a ticker and clicks Show. Uses an anonymous API. | No |
| Fifth API | Not named in the session **(confirm)** | |

Reason for the anonymous APIs: the data is already expired history. Only current alerts are charged for, so no login is needed.

### 3.2 Search request (`Get Option Alerts`)

Filters sent in the request when a user searches:

| Filter | Notes |
|---|---|
| Option types | Calls, puts, straddles. At least one must be selected. |
| Risk levels | A range such as 40 to 70 was shown **(confirm the scale)**. Cannot be empty. |
| Algo type | `RA` means **swing**. `All` returns both algo types. Another type was shown ("scale") but the transcript is unclear **(confirm)**. One algo type must be selected. |
| Alert date | Optional. "Today" in the demo. |
| Alert date 2 | Optional end of the date range. |
| Expiry date and a second expiry date | Optional. Any pair of the four date fields can be used. |
| Symbols | Optional list. |
| Profit % and entry price filters | Older SO Website filters, kept in the API and not used by the current UI. |
| Sort column and sort order | |
| Page number and rows per page | Paging. |
| Short opt-in | Boolean. If true, passed to the procedure as `Y`. |

**Validation behaviour:** the search fails if option type is empty, risk level is empty, or algo type is empty. Dates can be left out. Vardhan noted that the UI lets a user clear all three option types, and suggested radio buttons or a front-end check so at least one is always selected. A backend validation message should also be clear.

### 3.3 Request flow

```mermaid
flowchart LR
    UI["SO Website search"] --> CTRL["Controller<br/>GetOptionAlerts"]
    CTRL --> SVC["Option Alert service"]
    SVC --> USER{"User logged in?"}
    USER -- "Yes" --> REPO["Repository"]
    USER -- "No (top 10, anonymous)" --> HC["Hard-coded user ID"] --> REPO
    REPO --> SP[("Stored procedure<br/>builds SQL on the fly")]
    SP --> DS["Result data set"]
    DS --> SVC2["Service parses result<br/>row count, total count, columns"]
    SVC2 --> RESP["API response"]
```

Steps:
1. The controller receives the request and passes it to the Option Alert service.
2. The service gets the user information and checks whether the user is logged in. If not (the home page APIs), it uses a **hard-coded user ID**.
3. The service and repository check the request fields (symbols, sort column, sort order, and so on) and set the stored procedure parameters. Six level parameters (level 1 to 6) are set from the risk-level selection with some checks. Short opt-in becomes `Y` or not.
4. The repository calls the stored procedure with all those parameters.
5. The service parses the returned data set. It takes the row count and total count, then selects the columns needed (alert ID, alert date, symbol, start alert ID and others) to form the response body.

Vardhan said almost every API follows the same shape: parse the request, check login and subscription, set parameters, call the stored procedure, parse the result.

`Get Alert History` calls the same `Get Option Alerts` function in the service with different parameters. The stored procedure then returns a different result for it.

### 3.4 Stored procedure walk-through (read from the code)

The procedure is legacy and long. Stages in order:

1. **Parameter setup and debug checks.** There are manual checks for specific user IDs, used for debugging.
2. **Alert date setup.** If the alert date is today, it checks for weekday and weekend. For a non-trading day it takes the latest alert date from the core alerts table instead. Alert date range conditions use "less than or equal to" the end date.
3. **Historical price cleanup.** More deletes and inserts on price tables, and cleaning up log data.
4. **Expiry date and level defaults.** If these are empty, defaults are set (one case sets a level parameter to 4 and the rest to empty **(confirm)**).
5. **Variable declarations** for what will be returned, such as max profit-from percentage and max option entry price.
6. **Subscription check.** The procedure gets the user's subscription ID and checks the plan type. Several variables are set from the plan.
7. **Dynamic SQL build.** The procedure assembles the query as text, based on the parameters, and prints it before executing. It joins several views and tables with left joins.
8. **Filters in the built query:**
   - Alerts must be marked as processed by the driver (driver message queue index is `Y`). This is the legacy driver coupling from the 17 Nov session.
   - Alert type is either `base` or `straddle`. `base` is the primary alert and `straddle` is the straddle alert, as described in the earlier webhook service session.
   - Risk level filter from the request.
   - Duplicate alerts are excluded.
   - Alert date and expiry date conditions: with both dates given, a range is applied. With only the second date given, an equality is applied. The same pattern holds for expiry.
   - Symbol filter when symbols are passed.
9. **Profit percentage calculation.** Based on the maximum price after the alert and the option price.
10. **Sort and execute.** The sort column is chosen, the full statement is printed, then executed. The result data set goes back to the service.

### 3.5 Names to be filled in by the team

Vardhan read out table, view and procedure names, but the transcript is garbled for several. The exact names will be entered by the team (Dinesh or Mutyala Rao, "Bobby"):

| Item | Exact name | Filled by |
|---|---|---|
| Main alerts stored procedure (spoken as "MTJ SP get set up ... 25 delayed") | _to be filled_ | Dinesh / Mutyala Rao |
| Core alerts table (spoken as "MTJ SO alert") | _to be filled_ | Dinesh / Mutyala Rao |
| Views joined in the dynamic SQL (spoken as "view SO alert delayed" and another alert view) | _to be filled_ | Dinesh / Mutyala Rao |
| Other tables read or written by the procedure | _to be filled_ | Dinesh / Mutyala Rao |
| The fifth alerts API in the controller | _to be filled_ | Dinesh / Mutyala Rao |

**Tip from the session:** in SQL Server Management Studio, right-click the stored procedure and use **View Dependencies**. It lists both the objects the procedure depends on and the objects that depend on it, including tables and views. Vardhan said there is no clear count of how many tables the procedure touches.

---

## 4. Design Points Raised

### 4.1 Hard-coded user ID
For the anonymous home page APIs, the code passes a fixed user ID. Vardhan said this was the existing pattern and the code is tightly coupled, so it was kept. Agreed as a future code-cleanup task.

### 4.2 Deletes inside a read call
- Dinesh found that the stored procedure deletes and inserts price data on each call. The API layer itself has no delete.
- Vardhan said there is **no documented purpose**. His understanding is that intraday price data is very large (minute or second level), so only the latest data (for example the last 24 hours) is kept. It follows the same pattern as the pre-market movers: clean on each call instead of on a schedule. Many scheduled cleanup jobs also exist, so this could be a safety net that clears leftovers.
- Dinesh raised a security concern, because the home page API is anonymous and the procedure deletes data. Vardhan's view: it is not a problem, because the caller gets no data back from the delete and that data is meant to be cleaned anyway.
- **For team review:** an unauthenticated request path that triggers deletes may still hurt performance (the 17 Nov timeout is an example). It was not resolved in the session.

### 4.3 UI alerts versus webhook alerts mismatch
- The team earlier saw that alerts sent through the webhook and alerts shown on the SO Website do not match.
- Vardhan has a rough example that generates the on-the-fly query, saves it, and extracts the filters to apply to the webhook alerts. If the two differ, the likely cause is that filters were not extracted correctly, since the real filters are added dynamically based on the passed parameters.
- This was only described at a high level. The example itself was not walked through.

### 4.4 Front-end validation
- Add front-end checks (for example radio buttons) so option type, risk level and algo type are always chosen.

---

## 5. Known Weaknesses and Improvement Candidates

| # | Area | Issue | Suggested direction |
|---|---|---|---|
| 1 | Database | Alerts stored procedure is long and builds SQL as text. Hard to read and hard to change. | Document first. Consider simplifying over time. |
| 2 | Database | Deletes and inserts inside a read procedure, including for an anonymous API. | Move cleanup to scheduled jobs. |
| 3 | API | Hard-coded user ID for anonymous calls. | Remove in a code cleanup. |
| 4 | API | Search fails on empty option type, risk level or algo type with an unclear message. | Add front-end validation and clearer error messages. |
| 5 | Debug code | Manual checks for specific user IDs inside the procedure. | Review and remove. |
| 6 | Data quality | UI alerts and webhook alerts do not always match. | Compare the extracted filters with the procedure's dynamic filters. |
| 7 | Documentation | No list of tables a procedure touches. | Use View Dependencies and record the results. |
| 8 | Legacy filters | Profit % and entry price filters kept for an older UI. | Confirm whether they can be removed. |

---

## 6. Action Items from this Session

| # | Action | Owner | Timing |
|---|---|---|---|
| 1 | Review the session and the code, and prepare questions on the alerts API and stored procedure | Dinesh | Before next session |
| 2 | Follow the steps to give Sleek Options team members back-end subscription access. Part of maintenance activity. (Steps are covered in the 21 Nov KT document.) | Mutyala Rao (Bobby) and Dinesh | Next day or so |
| 3 | Fill in the exact stored procedure, table and view names (section 3.5) | Dinesh / Mutyala Rao | As they review |
| 4 | Plan the next session. Vardhan cannot do Thursday or Friday and offered Saturday. He will confirm in the group chat. | Vardhan / Anand | Confirm |
| 5 | Start next session with a 10 to 15 minute continuation on this topic, then move to a new topic | Vardhan / team | Next session |
| 6 | Continue the work on IB integration in parallel (Dinesh) | Dinesh | Ongoing |

---

## 7. Open Questions and Gaps

1. Exact object names (section 3.5).
2. The fifth API in the alerts controller.
3. Risk level scale and the meaning of the "scale" algo type.
4. Whether the home page APIs and procedure cleanup cause performance issues like the pre-market case.
5. Whether pre-market data feeds the alert logic.
6. The rough query-extraction example for webhook filters (not shown in detail).
7. How to grant subscription access in the back end (to be done by the team using the DB steps. The session did not show the steps).
8. The search filter demo is missing from the transcript (about 00:12 to 00:16).

---

## 8. Glossary

| Term | Meaning |
|---|---|
| SO Website | The Sleek Options Website. |
| SO Web API | The API behind the SO Website. |
| RA | Algo type for swing alerts. |
| Base alert | The primary alert. |
| Straddle alert | A straddle option alert, linked to a base alert. |
| Anonymous API | An API callable without login (home page data). |
| Driver | Legacy job that marks alerts as processed. The SO Website only shows alerts the driver has marked. |
| Dynamic SQL | SQL text built inside the stored procedure and executed at run time. |
| View Dependencies | SSMS feature that lists the objects a procedure depends on. |
