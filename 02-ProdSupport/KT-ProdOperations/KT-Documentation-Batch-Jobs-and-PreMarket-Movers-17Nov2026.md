# KT Documentation: Production Batch Jobs and Pre-Market Movers API

**Context:** #ProdSupport
**Source:** KT transition call of 17 Nov 2026, presented by Vardhan (Sleek Options). Transcript: `KT/Sleek Options - KT_ Transition Call-11172026.vtt`.
**Related:** `Sleek Options - KT Transition Call-17nov2026-MoM.md` (minutes and action items for the same session).
**Status:** INTERNAL. Built only from what was said and shown in this one session. Items the transcript did not make clear are marked **(confirm)**.
**Review status:** Pending team review.

**Naming:** "SO Website" means the Sleek Options Website. "SO Web API" is the API behind it.

This document is a reference for running and supporting the platform. The MoM records what happened in the meeting. This document records what the team needs to know afterwards.

---

## 1. System Map

```mermaid
flowchart LR
    POLY[("Polygon API<br/>market data provider")]
    subgraph VM["Production alerts VM (Windows)"]
        TS["Windows Task Scheduler"]
        BAT["Batch files (e.g. SO2_user.bat)"]
        TGET["TGet program (C#, .NET)<br/>SO3 folder"]
    end
    DB[("Production database<br/>SQL Server (confirm)")]
    API["SO Web API<br/>(Azure, confirm)"]
    WEB["Sleek Options Website (SO Website)<br/>front end by a third party"]

    TS --> BAT --> TGET
    TGET -- "pull via API calls" --> POLY
    TGET -- "store prices, generate alerts" --> DB
    API -- "read, stored procedures" --> DB
    WEB --> API
```

| Component | What it does | Where it lives |
|---|---|---|
| Alerts VM | Runs the batch jobs that fetch data and generate alerts. | Windows VM ("Prod VM") |
| Task Scheduler | Starts each job daily and restarts S4 if it stops. | On the VM |
| TGet | Main program, written mostly in C# (.NET). Fetches market data, stores it, runs the alert algorithm. `Program.cs` is about 20,000 lines in one file. | `SO3` folder on the VM desktop (current). `SO2` holds older versions. Legacy versions are on the G drive. |
| Polygon | Data source: bar data, minute and second trade prices, tradable option symbols, snapshots (historic data), option chains. The code pulls via API. Polygon webhooks exist but are not used. | External |
| Production DB | Stores price data and alerts. Holds stored procedures that process the price queue and serve the SO Website. | Hosted DB (server name not given) |
| SO Web API | Reads the DB and serves the SO Website. It does not generate alerts. | Source in a `SO Web API` solution on the dev server |
| SO Website | Displays alerts. Front end was built by a third party. | Public site |

**Key point:** TGet generates the alerts. The SO Website and SO Web API only display what is already in the database.

---

## 2. Batch Job Operations

### 2.1 How jobs are scheduled

- **Time zone:** trigger times follow US Eastern Time (ET), because jobs follow the trading day. The server's own time zone setting still needs to be confirmed **(confirm)**.
- **Automatic by default:** most jobs start and run on their own. The support role is to check for failures and restart what failed, not to start jobs daily.
- Each job is a Windows Task Scheduler task with its own trigger of **6:00 AM ET daily**. There is no single "start all" task.
- Each task's action starts a Windows batch file, which starts a program (for example `SO2_user.bat`). The program location is shown on the task's Actions tab.
- Task status is Ready, Running or Disabled. A task returns to Ready when it stops.
- Jobs should run through the whole market day and should not stop during it.
- **`Stop SO batch`** runs at **4:50 AM ET daily** and kills all jobs. Each job then restarts itself at 6:00 AM ET.
- **`Restart SO batch`** is a batch file, not a scheduled task. It is used for manual restarts. Vardhan prefers restarting jobs one by one.
- **`Batch Monitor`** repeats every **15 minutes**, checks whether S4 is running, and starts S4 if it is not. (The transcript mentions a 7:20 start time for this repeat. Confirm the exact trigger.)

### 2.2 Job inventory (as stated in the session)

Job IDs in this document are short (S4, S5 and so on). The full job IDs and purposes will be given in Vardhan's job list (action item 3 in the MoM). Update this table from that list when it arrives.

| Job | Role | Criticality |
|---|---|---|
| S4 | Main alert algorithm | Critical. Auto-restarted by Batch Monitor. |
| S5 | Gets "the code" data (likely stock or symbol codes) **(confirm)** | Critical |
| S6 | Gets option code data | Critical |
| S7 | Gets the price queue from Polygon | Critical |
| S9 | Processes the price queue (one stored procedure call in the DB) | Critical |
| Processing history | Not described | Required, less critical |
| Sleek action queue | Not described | Required, less critical |
| Next-earnings-date lookup | Finds the next earnings date per ticker | Required, less critical |
| Email queue and inbox processing | Not described | Required, less critical |
| Driver jobs (8 of them) | Originally sent alerts to chat rooms in parallel. The SO Website checks that the driver has processed each alert before showing it, so these must keep running until the coupling is reworked. | Legacy, but required |
| Twitter job and one other | **Disabled on purpose.** Do not start. | Disabled |

Minimum set to generate alerts: **S4, S5, S6, S7, S9**.

### 2.3 Daily morning check

1. Log in to the VM and open Task Scheduler.
2. Confirm every Ready job is Running. Disabled jobs stay disabled.
3. Look at the logs the jobs print on screen. Normal output means the job is healthy.
4. If a job is not running, check Event Viewer (section 2.4).
5. If everything is down, for example after a DB outage: retry by selecting all **Ready** jobs and running them. Do not select Disabled jobs.
6. Start order does not matter. A job that was paused or crashed picks up from where it left off. Vardhan's habit is to go through the list in order (S2 to S6 first).
7. Check that S7 and S9 are both running. Fetching the price queue without processing it produces no alerts.
8. Check the day's alert count. Zero or very low counts mean a problem even if every job shows Running.

### 2.4 Troubleshooting a failed job

| Step | Action |
|---|---|
| 1 | Open Event Viewer on the VM, then Windows Logs or Applications and Services Logs, then Application. Use Filter Current Log and select Error. |
| 2 | Read the error source. Entries from the .NET runtime show the function that failed. An example from 15 Nov was a null reference crash. |
| 3 | If the cause is external (for example the DB was down), restart the failed jobs as in 2.3. |
| 4 | If the crash repeats, it needs debugging in the TGet code. |

Limits to know:
- Event Viewer holds Windows-level and .NET runtime errors (TGet is a C# program). It is not a full application log.
- Jobs print logs on screen but **do not retain them**. Once the window closes, the output is gone.
- No proactive monitoring or alerting exists. A failure is found only when someone checks.

### 2.5 Impact of failures

| Failure | Effect |
|---|---|
| Price data missing for a ticker | No alert for that ticker. Vardhan called this acceptable in isolation. |
| No price data at all, or jobs not running | Zero alerts for the day. |
| Bad price data | Bad alerts are likely. |
| Driver jobs stopped | The SO Website may not show alerts. |
| Data-source shutdown | History: ActiveTech, the former provider, shut down. Alerts stopped, and the team traced the pipeline end to end to find the cause. They moved to Polygon. |

### 2.6 Code orientation (TGet)

- Entry point: `Main` in `Program.cs` reads the arguments passed by the batch file. The argument chooses the job type (for example `algo`, or `polygon test`).
- It then runs a **process loop** with if/else branches per job.
- Example 1, **Process Price Queue**: a single stored procedure call that processes the queue in the DB.
- Example 2, **Get Price Queue**: loads the symbols, then fetches price data for them from Polygon.
- The Polygon service lives inside the TGet project.
- Vardhan said he has not fully understood all of this code himself, and that Polygon's documentation should be followed to keep it current.

---

## 3. Pre-Market Movers API (SO Web API)

### 3.1 Request path

```mermaid
flowchart LR
    U["SO Website: SleekScan, Pre-Market Movers"] --> A["GET /api/premarketmover/<br/>GetPreMarketMoversByPositiveChanges"]
    A --> C[Controller] --> S[Service] --> R["Repository GetAll"] --> SP[("Stored procedure<br/>MTJ pre-market movers")]
    SP --> T[("Table: MTJ price history<br/>pre-market daily")]
```

The same path serves `GetPreMarketMovers` and related calls under `/api/premarketmover/`.

**Names to be filled in by the team.** The stored procedure and table names above are shown as spoken in the session ("MTJ pre-market movers", "MTJ price history pre-market daily"). The exact names will be entered by the team (Dinesh or Mutyala Rao, "Bobby"):

| Item | Exact name | Filled by |
|---|---|---|
| Stored procedure (pre-market movers) | _to be filled_ | Dinesh / Mutyala Rao |
| Table (price history, pre-market daily) | _to be filled_ | Dinesh / Mutyala Rao |
| Procedure that processes the price queue (S9) | _to be filled_ | Dinesh / Mutyala Rao |
| Temp table variable used for sorting | _to be filled_ | Dinesh / Mutyala Rao |

### 3.2 What the stored procedure does

1. Finds the maximum price-on date in the MTJ price history pre-market daily table.
2. **Deletes every row except that date.**
3. Inserts the remaining rows into a temp table variable.
4. Orders them by the requested field (name, volume or symbol) and returns them to the API.

The procedure never adds data to the table. Other jobs fill it. The table holds intraday trade data (about 600 to 700 symbols, with every trade per day, in the lakhs per day) and is not meant to carry over to the next day, so there is no backup of the deleted rows.

### 3.3 Incident: HTTP 500 on 17 Nov 2026

| Item | Detail |
|---|---|
| Symptom | Pre-Market Movers page failed. The network call returned HTTP 500. |
| Root cause | The delete runs inside every API call and was meant to clean up once a day. Nobody opened Sleek Scan for several days, so the table grew to about **4.5 million rows**. The delete then took around 11 minutes and the API call timed out. Every later call failed the same way. |
| Fix | Vardhan ran the delete manually, for all rows before the maximum date, which covered the period before 13 Nov up to 16 Nov. After it succeeds, the API works again. He said he would post confirmation. |
| Recurrence risk | High. It happens again if no one calls the API for a few days, or whenever the table is large at call time. |

### 3.4 Planned fix (not done)

- Schedule the cleanup as a database job each day, any time before US market open (for example 6 AM EST, or midnight, 3 AM or 4 AM New York time).
- Then remove the delete from the stored procedure so the API only reads.
- The DB scheduler to use is undecided. Vardhan suggested looking at it, starting with how the max-date delete would be called. Dinesh owns this as a future item.

### 3.5 Other design observations from the session

- The temp table and insert exist only to support ordering. Dinesh pointed out that a plain select with `ORDER BY` would be enough. Vardhan said this was inherited and its reason is unknown.
- The SO Website front end polls `GetAlertsDataAndCaptions` continuously to refresh the date-posted dropdown. This wastes resources and can freeze the browser. A browser-based notification mechanism was suggested instead.
- Stored procedures have no documentation. Dinesh asked for a list of which exist and which are in use. The team should build it as work proceeds.

---

## 4. Order Placement Note: RY symbol

Raised by Dinesh while testing option orders:
- IB (IB care in the transcript, presumably Interactive Brokers **(confirm)**) rejected an RY option because the contract ID did not match on expiry and price.
- Vardhan's explanation: the Tradier accounts receive only a selected list of symbols (shown on a configuration screen the transcript calls "alt radar" **(confirm)**), and RY is not in that list. The C2 account might have had it.
- Status: Dinesh will tell Anand that Tradier places orders only for particular symbols. Vardhan said the check can start from the Azure logs.

---

## 5. Known Weaknesses and Improvement Candidates

| # | Area | Issue | Suggested direction |
|---|---|---|---|
| 1 | Monitoring | No alerting. Failures are found by manual morning check only. | Add job health checks and alerts, including a low-alert-count alert. |
| 2 | Logging | Job output is not retained. | Write logs to files or a log service. |
| 3 | Code | `Program.cs` is about 20,000 lines in one file. | Break into modules over time. Needs documentation first. |
| 4 | Database | Delete runs inside the API call. | Move to a scheduled DB job (section 3.4). |
| 5 | Database | Temp table and insert used only to sort. | Simplify to a select with order by. |
| 6 | Front end | Continuous polling of `GetAlertsDataAndCaptions`. | Use a notification mechanism. |
| 7 | Driver jobs | Legacy coupling: the SO Website only shows alerts the drivers processed. | Rework, then retire the drivers. |
| 8 | Documentation | No list of jobs, stored procedures, or repos. | Vardhan lists jobs and repos. Team documents procedures. |
| 9 | Data source | Single provider (Polygon) and manual pull. | Keep up with Polygon docs. Webhooks are an option. |

---

## 6. Open Questions and Gaps

1. Full job IDs with purposes, and the Git repo names for TGet and SO Web API (Vardhan's document).
2. Existing batch job documentation. Vardhan to ask Shekhar.
3. Meaning of S5 ("the code") and the descriptions of the less critical jobs.
4. The server's time zone setting (trigger times are meant to be ET) and the exact Batch Monitor trigger.
4a. Exact stored procedure and table names (Dinesh or Mutyala Rao).
5. Which DB scheduler to use for the daily cleanup, and who owns it.
6. Where the DB and Web API are hosted. Azure was mentioned only for logs.
7. Access details: how to give Sleek Options team members back-end subscription access to the SO Website. This is a DB operation for a later session.
8. A second Event Viewer error example (Vardhan will share).
9. Confirmation that the manual delete finished and that the API recovered.
10. Whether the later KT recordings (18 and 21 Nov, in the `KT` folder) change any of the above. This document does not cover them.

---

## 7. Glossary

| Term | Meaning |
|---|---|
| TGet | The main program (mostly C#, .NET) that fetches market data and generates alerts. |
| SO / SO3 / SO2 | Folder and file prefix for the Sleek Options code on the VM. SO3 is current. |
| Polygon | Market data provider that replaced ActiveTech. |
| Bar data | Price summary per time period (for example per minute). |
| Option chain | The list of available option contracts for a symbol. |
| Price queue | Incoming price data waiting to be processed (S7 fetches it, S9 processes it). |
| MTJ | Prefix on the pre-market tables and procedures. Meaning not explained. Exact names to be filled by the team. |
| SO Website | The Sleek Options Website. |
| Driver | Legacy job that used to send alerts to chat rooms. |
| Event Viewer | Windows tool for system and .NET runtime errors. |
