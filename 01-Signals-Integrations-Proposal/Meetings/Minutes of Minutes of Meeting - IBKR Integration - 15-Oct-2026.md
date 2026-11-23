# Minutes of Meeting – Oct 15th

**Date:** October 15, 2026 (Thursday)
**Meeting Title:** IBKR Integration – Testing Strategy & Gateway Deployment (Working Session)
**Session Type:** Working Session / Knowledge Transfer (KT)
**Recording:** "General Updates and Scoring Algorithm- KT (Oct 15, 2026)"

## Attendees
- Anand Vardhan (Lead / Facilitator)
- Vardhan (Developer – Sleekoptions webhook / integration side)
- Shekar (Technical – Sleekoptions environment, infrastructure & access owner)
- Dinesh Vemana (Developer – IBKR integration layer) — joined late due to power/network issues
- Prasanna (Coordinator)
- Chandu (invited; unavailable — in another meeting)

---

## 1. Architecture Recap
- Anand recapped the three-layer design:
  - **Left layer:** the webhook, which sends an alert to the utility code.
  - **Middle layer:** the utility code, which relies on the **IBKR (IB Care) gateway**. This requires **Java 17** and the IBKR gateway to be running at all times for placing orders without connection discrepancies.
  - **Right layer:** execution via the gateway, which returns a response.
- Flow: once connected, an **order entry** is placed → a payload is formed at the middle layer → the order is placed/executed via the gateway → the response is handled and **persisted into three tables** created by Diceworks.
- **Order exit / sell** also creates a payload for execution, happening in **three staged exits** (exit 1, exit 2, exit 3).

## 2. Exit Scenarios Clarified
- **Exit 3 never comes alone.** It is always preceded by either:
  - an exit 1 followed by an exit 3, or
  - exit 1 and exit 2 both having occurred, then an exit 3.
- **Emergency exit:** Exit 3 can also come as an emergency when the symbol is losing around **60% of its total value** — in that case it sells the full quantity (subject to some conditions).
- What determines an exit 1 vs. an emergency exit comes **from the alert itself**, based on expiry date, option metadata, etc.

## 3. Definition of a Successful Test
- A successful test = the payload gets through and returns a **200 response with valid values**, and **persistence and logging** are both done correctly.
- This whole operation is what needs to be tested; the open question was **where** to test it.

## 4. Testing Environment Problem
- There is **no dedicated dev/test environment** for this, because the dev instance cannot hold or throw the alerts.
- Alerts are **subscription-based and only available in prod**.
- Therefore, **live testing in prod** may be required — with the confidence of having run enough read-scenario testing using a **paper account** first. If it works there, it should work in the target environment.
- Dinesh shared code and deployment instructions; Vardhan was requested to take it up, ideally into a dev environment, otherwise into prod using a paper-account trade.
- Two accounts are available for this.

## 5. Testing Strategy (Vardhan)
- Best way to test with live alerts: **deploy on prod and connect it to the paper account**, so no real money is involved; then verify logging and that the database tables are being populated correctly.
- **Manual / unit-level testing** is also valuable:
  - Run the **stored procedure** with sample values to confirm the table gets populated.
  - Verify that when an alert comes in, the code correctly builds the payload (possibly already tested by Dinesh — to be confirmed). This can serve as a unit test.
- The **real end-to-end / integration test** on prod is going through the gateway.

## 6. Access & Gateway Deployment Question
- Vardhan confirmed he has the required access.
- Open decision: **how to deploy the gateway.** The utility layer is just added code in the existing (webhook) services, but the **IB Care gateway is a new addition** — deployment approach to be picked up with Shekar (infrastructure).
- Anand to pull in Shekar; files Dinesh sent were emailed to Shekar (Admin at Sleekoptions).

## 7. Interim Approach – Run on Dev Instance Locally
- Vardhan proposed: even before putting everything on Azure, run it on the **dev instance**, which is already connected to the **prod DB**.
- During **market hours** when alerts come in, spin up the gateway and run it locally so that at least some alerts flow through this path → the gateway → the **paper account**.
- No data would be written into the database except the three required tables.
- Request: grant **write permissions only to those 3 tables** so the utility code runs smoothly; everything else **read-only**. The utility code only writes to these tables via **stored procs** and does not touch other tables — ensure no other stored procedures are called.

## 8. Gateway Setup Discussion (with Shekar)
- Anand recapped for Shekar: deploy Dinesh's code to a dev instance, test with a paper account, point to the **prod database as read-only**, giving write permission only to the three new tables (where requests/responses are written).
- Test scenarios identified: entry orders and the exit stages (combinations), and which layer to call.
- **Gateway deployment (Shekar's guidance):**
  - To test, set up the gateway in the same environment and use **localhost** to validate changes; dev code points to the prod DB.
  - When configuring the DB, use an **IP address** instead of localhost.
  - Configuration pattern to confirm with Dinesh: the IBKR gateway stores **user creds in the DB** but configures the gateway **in the code** (as done for other systems).
- Gateway run mechanics (Anand): it is a simple downloaded package requiring **Java 17+**; once Java and environment variables are set, it runs via a **run batch file** with a `config.yaml` parameter. A config file holds the **host URL**; the final call = base host URL + endpoint.

## 9. Decision – Deploy Gateway as a Docker Instance
- Agreed to run the gateway as a **Docker instance** (as Dinesh has been doing) so all dependencies stay contained.
- This also makes the later move to **Azure** easier (deploy as a Docker instance there).
- Key thing to handle: **how the host is being called**.
- Vardhan noted he is not very familiar with Docker setup on the dev server and asked for help, or to do it once access is granted.

## 10. Access & NDA
- Dinesh currently has **read (not commit)** access to the repo.
- Shekar to provide the correct repo access. The **NDA process is in progress**, but it is fine to share the environment in the meantime.
- Shekar to provide **dev server access today**; Dinesh can set up the Docker instance on the dev machine, and the team will work together **tomorrow** to complete setup.

## 11. Account Details & Configuration
- DB changes are **done** — tables created and stored procedures created.
- Account-related details: still to be inserted. Anand or Prasanna to share account details.
- Account configuration (which account to use) lives in `appsettings.json`; Vardhan to refer to Dinesh's instructions to confirm exact placement.
- Possible need to **add an account ID column** to the database table if an account ID is introduced.
- Per the shared guide (point #2 – Gateway / Azure deployment folder + IP): there is a zip file and guide that run the **IBKR client portal gateway with auto-login as a single Azure Container Instance**. The guide includes both CLI and portal steps. Account settings go in the database; the gateway host URL goes in `appsettings.json`.
- The part Vardhan needs help with (from Shekar or someone else): **deploying the gateway as an instance on Azure**.

## 12. Today's Work – Local Dev Attempt
- Shekar's direction: first get it deployed and tested on the **local dev box** before moving to Azure.
- Vardhan to **update the webhook service files** with the shared code today and ensure everything matches the implementation, so it's ready for tomorrow's Docker setup and local run.
- The code already has a **docker-compose** file set up.

## 13. Docker Issue Encountered
- Running the gateway failed — **"cannot find the specified file"**; the Docker build did not proceed.
- Root cause: **Docker is not set up on the dev instance** (which is itself a VM). Docker must be installed/set up first.
- Error observed: *"Docker Engine access is denied"* — an **access issue** while setting up the Docker API proxy / named pipe.
- Dinesh (after joining) attempted to help: check for a parallel Docker, consider uninstalling/reinstalling Docker Desktop completely, verify Docker Desktop is running, and try building from the command prompt.
- Shekar's fallback: if the Docker container cannot be deployed on the dev instance, **deploy into Azure** (Container Apps / Docker) and configure it there.
- The session was a working/troubleshooting session; Anand stopped the recording as it did not need to be retained.

---

## Decisions Made
1. **Deploy the IBKR gateway as a Docker instance** (not a bare process) — simplifies dependencies and the later move to Azure.
2. **Connect to the prod DB with read-only access**, granting write permission **only to the three new tables** used by the utility code.
3. **Test using a paper account** so no real money is involved; verify logging and table population.
4. **Run on the dev instance locally first** during market hours (alerts feed only prod); move to Azure afterward.
5. **Grant dev server + repo access today**; proceed despite NDA being in progress (NDA to be completed separately).
6. Combine **manual/unit tests** (stored proc, payload build) with the **end-to-end integration test** through the gateway.

---

## Action Items

| # | Action | Owner | Notes / Due |
|---|--------|-------|-------------|
| 1 | Provide correct repo access and dev server access | Shekar | Today |
| 2 | Set up Docker on the dev instance / VM (currently not installed; access-denied error) | Vardhan / Dinesh | Blocker — before Docker run |
| 3 | Set up the gateway Docker instance on the dev machine | Dinesh (with Vardhan) | Tomorrow |
| 4 | Update webhook service files with the shared code and confirm parity with the implementation | Vardhan | Today |
| 5 | Grant write permission to only the 3 required tables; keep the rest read-only | Shekar | During setup |
| 6 | Share IBKR account details to be inserted into config/DB | Anand / Prasanna | — |
| 7 | Confirm where account configuration goes (`appsettings.json` vs. DB) and whether an account ID column is needed | Vardhan / Dinesh | Per Dinesh's instructions |
| 8 | Follow the deployment guide to run the IBKR client-portal gateway (auto-login) as an Azure Container Instance | Vardhan (with Shekar) | After local test |
| 9 | Fallback: deploy the Docker container into Azure if dev-instance Docker setup is not possible | Vardhan / Shekar | If blocked |
| 10 | Reconnect to continue setup and testing | All | Tomorrow (~same time) |

---

## Next Steps
- Resolve the **Docker setup / access-denied issue** on the dev VM (install Docker, fix engine access).
- Point the dev instance at the **prod DB (read-only + 3 writable tables)** and connect to the **paper account**.
- Run the gateway (Docker) and the webhook utility locally during **market hours**; observe logs and confirm the three tables are populated.
- If the dev-instance Docker route stays blocked, **deploy to Azure** (Container Apps / Docker) and configure there.
- Reconvene the next day to complete setup, then validate end-to-end through the gateway.

---

*Minutes prepared from the recorded working session transcript: "General Updates and Scoring Algorithm- KT (Oct 15, 2026)". This was a hands-on working/troubleshooting session; some portions were screen-share driven and not fully narrated.*
