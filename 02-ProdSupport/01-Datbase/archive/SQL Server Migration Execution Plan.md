# SQL Server Migration Execution Plan

Prepared 23 December 2026. Draft for client review.

## Urgent: deadline

- The reclaim date is **23-Dec EST**, which ends at **10:30 AM IST on 24 December**. Get a written extension today.
- “Reclaim” usually means the provider takes back the old server: shut down, deprovisioned and possibly wiped. DB Mart must confirm what it means here.
- 3 days can be enough to copy the data, but only if access works now. It leaves little room for testing, fixes or rollback.
- Request **at least 2 weeks from the day access works**: 1 week to migrate and test, 1 week to stabilize with the old server still available.

### Message to send DB Mart

> We cannot connect to the new server by RDP or SQL Server, so migration cannot start. Production depends on the old server. Please confirm in writing today that it will not be shut down or wiped, and extend the reclaim date to at least 2 weeks after access is working.

## Changes to the proposed approach

- Back up to a network share or the new server. The old C: drive was nearly full and may not hold a large backup.
- One full backup is not enough. Data keeps changing, so add log backups and a final tail-log backup after applications stop.
- Move logins, jobs and server settings separately. They are not inside user database backups.
- Store old and inactive database backups **off the old server**, verified, before it is reclaimed.
- Do not restore master, model or msdb over the new server.

## High-level plan

| Stage | Outcome | Target |
| --- | --- | --- |
| 1. Access and extension | Connected, dates agreed | Immediately |
| 2. Safety backups | Verified copies off the old server | Day 1 |
| 3. Prepare new server | Configured to match | Day 1 |
| 4. Trial restore and test | Issues and timing known | Days 2–4 |
| 5. Cutover | Applications on new server | Approved window |
| 6. Stabilize | Signed off, old server released | 1 week |

Days count from working access and assume the extension.

## Detailed tasks

### 1. Access and discovery

- [ ] Get RDP and SQL access (firewall, VPN, IP allow list, port, credentials).
- [ ] Compare SQL Server version, edition and collation. The new version must be the same or newer.
- [ ] List databases, sizes, recovery models, owners and applications.
- [ ] List every connection string, report, integration and scheduled task.

### 2. Safety backups

- [ ] Check existing backup jobs and where backups go.
- [ ] Take full backups of all user databases, including old and inactive ones, with CHECKSUM and compression.
- [ ] Back up any TDE or backup encryption certificates with their private keys.
- [ ] Copy off the server and run RESTORE VERIFYONLY.
- [ ] Export logins (with SIDs), jobs, linked servers, Database Mail and server settings.

### 3. Prepare the new server

- [ ] Put data, logs, TempDB and backups on separate drives where available.
- [ ] Set memory, parallelism, TempDB, file growth, service accounts and permissions.
- [ ] Create logins, linked servers and jobs, with jobs disabled.
- [ ] Set up backups, monitoring and disk alerts.

### 4. Trial restore and test

- [ ] Restore copies of the active databases and record copy and restore times.
- [ ] Run DBCC CHECKDB and fix orphaned users.
- [ ] Point a test application at the new server. Block test jobs and emails from reaching real users.
- [ ] Test logins, key reads and writes, reports, integrations and performance.

### 5. Cutover

- [ ] Get go/no-go approval and announce the downtime.
- [ ] Before the window: restore a fresh full backup WITH NORECOVERY, then apply log backups. Make sure no other job sends log backups elsewhere.
- [ ] Stop applications and jobs.
- [ ] Take the tail-log backup WITH NORECOVERY, restore it, then recover the database. For SIMPLE recovery databases, use a full plus differential backup with writes stopped.
- [ ] Compare row counts and key totals.
- [ ] Point each production application to the new server.
- [ ] Smoke test, then open to users and enable jobs.
- [ ] Take a full backup on the new server.

### 6. Stabilize

- [ ] Monitor errors, performance, jobs, backups and disk space daily.
- [ ] Confirm nothing still connects to the old server.
- [ ] Get client sign-off before the old server is released.

## Rollback

- Before users write to the new server: recover the old databases and point applications back.
- After users write: the new data must be moved back first. Agree who decides, and by when.

## Questions for DB Mart

1. What happens at reclaim: shutdown, deletion or both? At what exact time?
2. Can you extend to 2 weeks after working access?
3. How do we connect to the new server, and what must be opened?
4. What SQL Server version, edition and licence does it have? Do we get sysadmin?
5. How can we transfer files between the servers, and how fast?
6. Will you migrate anything, or only provide the server?
7. Will the IP address or server name change?
8. Can you take a snapshot of the old server and keep it? For how long?
9. Who supports us during cutover, including holidays?

## Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| Old server reclaimed before migration | Written extension today; backups off the server |
| No access to new server | Escalate with DB Mart and client management |
| Old disk fills up | Back up elsewhere; monitor free space |
| Slow transfer of about 260 GB | Time a trial copy; restore the full backup early |
| Login or job failures | Script and test them beforehand |
| Application still uses old server | Inventory connections; monitor old sessions |
| Holiday staff unavailable | Confirm named contacts and approvers |
| Failed cutover | Rehearse; set a rollback cut-off time |
