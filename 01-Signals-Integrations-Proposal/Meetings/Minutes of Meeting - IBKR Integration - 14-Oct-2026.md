Minutes of Meeting

Meeting Title: General Updates, Sleekoptions-IBKR Integration & Scoring Algorithm KT

Session Type: Working Session / Knowledge Transfer (KT)

Recordings: Part 1 - 'General Updates and Scoring Algorithm- KT'; Part 2 - 'General Updates and Scoring Algorithm- KT (1)'
### Attendees 1
Anand Vardhan - Lead / Facilitator

Vardhan - Developer (Sleekoptions webhook / integration side)

Dinesh Vemana - Developer (IBKR integration layer)

Shekar - Technical (Sleekoptions environment & access owner)

Prasanna - Coordinator

Prakyath - Developer (Scoring model)
### Part 1 - Initial Working Session (before Shekar joined) 1
Source: 'General Updates and Scoring Algorithm- KT'
### 1. Context Setting & Deployment Options 2
Anand set context for Dinesh: integration is fine in principle, but code must be written in the web services (WebServices.cs) file - spot the right condition/place and call the IBKR integration layer Dinesh wrote.

Two things needed: (a) how to call the IBKR integration from the web services code, and (b) how to deploy.

For a local build, Dinesh needs whatever Sleekoptions is doing - a database instance / DB snapshot, plus the entire web services code, built locally with the Sleekoptions code and integration code, running in Docker with the IBKR gateway.

A local instance and an Azure instance can connect to the same database and read from the same topic.

Framed as the only option available at that moment (per Chandu); Chandu to be available later (10 his time / 10:30 India time).

First priority: Sleek alerts integration with Dinesh's code and how to test it; if a database is needed, take a DB snapshot. Dinesh to drive where the code goes.
### 2. Straddles - Scope & Filtering 2
Vardhan asked how straddles are handled in Dinesh's code.

Anand clarified straddles are NOT currently counted. Initial scope (per Bhargav) is a simple primary entry and primary exit with staged exits (1, 2, 3). Straddles move to a second phase.

Alerts are filtered using the option type in the payload. Straddle restriction not added yet; can be filtered out by option type (parallel) to avoid straddles for now.

Action noted: if straddles are not to be handled, they must be filtered out in some manner.
### 3. Gateway URL / Session Behavior 2
Vardhan asked whether the URL is always the string 'latest' (as seen in the shared code files).

Dinesh: the gateway part is changeable, not fixed to 'latest'. The URL comes from appsettings.json, and there is a gateway session-creation API.

An auto-login script / watcher in the gateway registers a user with the API whenever anyone logs in via the gateway URL; the hosted URL and session info are released/stored. The URL changes per gateway session.

Because IBKR does not provide a platform-based API, this is handled session-based on a self-hosted gateway (not platform-based).

The URL to call IBKR is NOT a constant - it is dynamic. In the handler, the base URL is passed in from the caller; if no account ID is in the payload, it uses the active gateway session's URL.
### 4. Exit Logic & Database Dependency 2
Vardhan asked whether exits check the entry mapping in the database.

Dinesh: exits are decided from the payload only (exit 1 / 2 / 3), not from any database lookup.

Anand: this is because Sleek alerts are not integrated yet, so there is no way to rely on whether the entry is in the database. Whatever is written now is an assumption. This is why Sleek alerts integration is needed.
### 5. Why This Route - Utility Packet & Integration Help 2
Vardhan recapped a utility packet shared earlier to integrate.

Anand: initial idea was to run a dev instance and mimic the whole flow, which required access to code; NDA and formalities must happen. After discussing with Shekar, the plan was to proceed with integration possibilities.

Dinesh had been on the Saturday call; agreement: if deployment/integration help is required, Vardhan can help. Integration steps were shared because it is more than a plain integration - spot the code, insert the logic, and install the IBKR-provided Java-based gateway responsible for connectivity and endpoint access.
### 6. Testing Approach - Triggering Alerts Locally 2
Idea: mimic the Sleek alerts triggering the IBKR code in local. If a DB insert is the trigger, prepare inserts that cause triggers.

Mechanism: when an alert lands in the DB, that is the event for the webhook/trigger to fire. The trigger logic lives in the database itself.

Proposal (Vardhan): recreate the trigger logic - when an alert is inserted into the table, put it in a message queue, and the queue calls a service (which could be the IBKR handler).

Dev server exists but its database is still connected to the prod database. Writes would affect prod; reads are fine. In dev, an alert insert into the prod DB would be passed to the IBKR integration layer, invoking Dinesh's code, which uses only a paper trading account for now (mimics buying, not actual buying).
### 7. Dinesh's Testing Needs 2
Dinesh proposed running the database locally and requested shared DB table structures (schema only, no data) plus 10-20 past alerts to insert one by one and check webhook handling.

Alternative: a Postman collection with past data to push to the controller and validate the script without the database. Okay for testing but not ideal.

Data/schema-sharing questions deferred to Shekar.
### 8. Where the Code Is Inserted 2
Dinesh showed (screen share) that the book/alert handling services are not changed - a single point/line is added in their controller to call the separate IBKR handler function.

Configuration was added by Dinesh's side; the payload (JSON) is already generated by the existing flow, then forwarded to the IBKR handler.

Everything is conditionally driven (paper vs. live account). The live/paper difference is only in credentials - URLs stay the same; changing credentials switches to a live account.

Exit handling (exit 1/2/3) is based purely on the payload because there is no database to verify equivalent entries. Once integrated with the DB, more logic is needed to verify an equivalent entry exists for a given exit (by teller/alert ID).
### 9. Pause 2
The team paused and stopped the recording to resume when Vardhan and Chandu/Shekar were both available.
### Part 2 - Continued Session (with Shekar) 1
Source: 'General Updates and Scoring Algorithm- KT (1)'
### 10. Recap for Shekar 2
Anand recapped: the ask is to either deploy or do the integration to call the IBKR integration layer (Dinesh's code). The team had figured out where to insert the code and how Dinesh's code is layered; that part was exchanged.

Remaining question: how to test it. A dev instance is needed to mimic the Sleek alerts, integrate, and test using a paper account as the first step. If it works, promote to prod and do the same deployment there, then turn off the dev.
### 11. Dev vs. Prod Database (Shekar's Clarification) 2
There are separate DBs for dev and prod, but live alerts feed only prod. There is only one subscription, which cannot be shared between dev and prod.

To test with live alerts, the dev environment must point to the prod DB. Recommendation: make code and DB-related changes against prod, then connect that prod instance to the dev instance to validate in dev before going to prod (not test directly in prod).
### 12. Decision - Use the Dev Server via RDP 2
Vardhan asked if giving the team access to the dev server would be easier. Shekar agreed - the dev server (Azure instance) already has all the integration. Access is better than sharing passwords.

Vardhan had already looked at the code integration and tried it on the dev server. The dev server is connected to the production database, so during market hours the team can watch logs by running the local instance.

Plan: Vardhan to show how to test in the local dev instance, then access will be provided.
### 13. NDA / Access 2
Access is gated by an NDA, in the process of being signed. Anand to send the NDA draft to Shekar within ~1 hour after self-review; once Shekar is OK with the draft, Vinod will send a signed copy.

This work does not have full dependency on the Sleekoptions environment; prep can be done in isolation. The actual integration step is what needs the shared environment.

To avoid delay, Vardhan will demonstrate how he tests in the local dev box so Dinesh is aware, then do the integration via RDP to the Azure dev server.
### 14. Priorities & Timeline 2
Anand introduced Prakyath as the developer for the scoring model; KT is split into scoring and production operations, with sessions mixed across days.

Shekar stressed IBKR integration is the priority (it has been waiting). Per shared timelines, it should go to prod this week; getting into the dev environment would expedite it.

Agreed objective: complete testing this week, then target prod and test live. Any risks/blockers to be raised in the group - tag Chandu or Bhargav for business, Shekar or Shimming for technical.

Anand and Shekar dropped off to work on the NDA while Vardhan, Dinesh, and Prakyath continued.
### 15. Single vs. Multiple Accounts / Gateways 2
Vardhan confirmed the focus for now is one IBKR account. (Shekar noted two live accounts exist - one created by Shekar, one by Bhargav.)

Question: how to get the URL to call for each account (e.g., Sleek 2025 paper and Sleek 2026 paper).

Dinesh: in Docker, different sessions are registered in the database with their URL. When a user authenticates, that session is registered with the URL. The webhook passes the account ID, used to filter the right session/URL; or all active sessions can be queried to perform the right call.

Session validity is auto-checked periodically (approx. every 30 minutes); if invalid, re-authentication is triggered. The DB stores which account is linked to which URL and whether the session is active.

Shekar summarized: there is one common gateway endpoint for any user; what differentiates users is credentials (and sessions). The host URL and endpoints never change - only user credentials change account to account.

Open item: how to call the changing URL - likely query the DB for the user/session and hit that URL. Dinesh to show the code for how the correct URL is resolved from account info. Vardhan to touch base again as this part is slightly confusing, but the general approach makes sense.
### 16. Webhook Service Walkthrough (Vardhan) 2
appsettings.json holds a URL and an API key/ID (e.g., normal ID or IBKR), plus filters - algorithm type, symbols, and option type.

Flow: load all configs -> loop over each webhook (each is an API call) -> call BuildPayload -> the URL is where the alert is posted to the broker (Tradier / IBKR / whoever).

For entry alerts, filtering is applied: underlying price >= 5, filter by algo type, and check the symbol is in the allowed list - only then build the payload.

Straddles in build: check if the alert is a straddle; if so, look at the strike description - if it indicates calls it's a call type, else a put type - and set the option-type values. At the DB level a straddle already arrives as two different alerts (opposite positions); the only task is to read the strike description and set call/put.

Gap identified: Dinesh's handler does NOT have this filtering logic yet. Dinesh to add equivalent filtering and straddle option-type detection, and to compare his implementation with the Tradier implementation (filtering + entry/exit word detection changes).

Code runs on a remote VM (dev server), not a personal machine; it is not deployed to Azure yet - only run locally on the VM so logs can be observed when alerts are posted. The connection is to the production database and is read-only for alerts (safe).

Dinesh has read-only (not commit) access to the SO Web API GitHub. Suggested first step: read through the webhook service along with appsettings.json.
### 17. Credentials Handling (Good Practice) 2
Vardhan recommended keeping only the ID in appsettings.json and fetching the API key/credentials from the database / environment variables (ENV) rather than committing secrets.

Noted as good-practice future work; for now, test values can be commented out rather than committed. Dinesh to run the NDA, get access, and test on the VM; locally he can enable/disable the handler and test within the existing code base.
### 18. Multiple Configs / Scalability (Prakyath) 2
Prakyath raised that per-ID webhooks/configs could become complex at scale - each ID effectively a separate config; 10 IDs -> 10 configs.

Clarified: there is a single webhook/gateway that handles multiple things based on config; multiple configs can carry multiple data points. A single gateway (Docker) is used now; multi-gateway (per account/user) is future work.

Current design targets a small set of users, so this is acceptable now. In future, each config becomes a row in a configurations table, read dynamically from the table instead of hard-coded - scaling would then mean updating servers/URLs as needed.

Confirmed: IBKR gateway/account ID is not hard-coded - it is read from the table; account-to-config mapping lives in config/DB.
### 19. Wrap-up & Next Day 2
Dinesh confirmed he is clear. Prasanna confirmed the team will connect the next day at the same time (~9 AM).

Decision: IBKR / Sleekoptions integration is the priority and will be addressed first; the Scoring Algorithm KT (needs a code walkthrough / ML notebook review) will follow once IBKR is on track. Which topic to take up next day depends on today's progress.

Dinesh to review the previous Scoring KT recording (ML notebook / API walkthrough) and post any needs in the WhatsApp group; Vardhan to reply.
### Decisions Made 1
Dev server (Azure, via RDP) is the chosen path for integration and testing; the local-only route is dropped.

Dev environment will point to the prod DB for testing (reads only), since live alerts feed only prod and there is a single subscription.

Straddles are out of scope for now and must be filtered out; straddle handling (call/put via strike description) is deferred to phase 2.

Single account / single gateway is the focus for initial testing; multi-gateway / multi-account support is future work.

Credentials should move to DB/ENV (future improvement); avoid committing secrets to appsettings.json.

IBKR integration is the top priority this week; Scoring KT is deferred to the next day.

Target: complete testing this week and promote to prod, then test live.
### Action Items 1


| **#** | **Action** | **Owner** | **Notes / Due** |
| --- | --- | --- | --- |
| 1 | Finalize self-review and send NDA draft to Shekar | Anand | Within ~1 hour |
| 2 | Review NDA draft; arrange signed copy via Vinod | Shekar / Vinod | After draft review |
| 3 | Grant RDP access to the dev server (Azure instance) after NDA | Shekar | Post-NDA |
| 4 | Add filtering logic to IBKR handler (price >= 5, algo type, symbols) and straddle option-type detection | Dinesh | Before integration test |
| 5 | Compare IBKR handler implementation with the Tradier implementation | Dinesh | - |
| 6 | Demonstrate how to run/test the webhook service in the dev/local box | Vardhan | For Dinesh understanding |
| 7 | Review webhook service code together with appsettings.json | Dinesh | - |
| 8 | Test handler locally with ~20 past alerts / Postman collection (read-only, no triggering) | Dinesh | Interim validation |
| 9 | Move API key/credentials to DB/ENV instead of appsettings.json | Dinesh | Future work |
| 10 | Post blockers/risks/data needs in WhatsApp group (tag Chandu/Bhargav for business, Shekar/Shimming for technical) | Dinesh / Vardhan | Ongoing |
| 11 | Review previous day Scoring KT recording (ML notebook / API walkthrough) | Dinesh / Prakyath | After IBKR priority |
### Next Steps 1
Complete NDA -> grant dev server access -> perform integration on the dev server.

Validate end-to-end using the paper trading account during market hours (observe logs).

Based on results, promote to prod and perform live testing this week.

Reconnect the following day (same time, ~9 AM) to decide whether to continue IBKR integration or resume the Scoring Algorithm KT.

Minutes prepared from the recorded KT/working session transcripts, in the order of the attached files: Part 1 - 'General Updates and Scoring Algorithm- KT'; Part 2 - 'General Updates and Scoring Algorithm- KT (1)'.


