# Migration Plan: Target 5 January 2027

Proposed dates, to be confirmed with the client and DB Mart. Access to the new server is needed by **28 Dec**.

| Milestone | Dates | Work | Exit criteria |
|---|---|---|---|
| Preparation | 24-28 Dec | Access, inventory, backups | Verified backups |
| M1: DB move | 29 Dec | Full backup restored to new server | CHECKDB clean, users mapped |
| M2: Apps to Azure test space | 30 Dec | Deploy and connect apps to the test copy | Apps start and log in |
| M3: App testing with new DB | 31 Dec - 4 Jan | Functional, integration, report, performance tests | No critical defects, client sign-off |
| Go/No-Go | 4 Jan | Review checklist | Approved |
| M4: Differential restore and cutover | 5 Jan | Final restore, repoint production | Smoke test passed |
| Stabilisation | 6-19 Jan | Monitor, fix | Client sign-off |
| M5: Retire old DB | 20 Jan | Final backup, offline, retire | Before 23 Jan |

## Important for M4
A differential cannot be applied to a database already recovered for testing. On 5 Jan, first restore the full backup again WITH NORECOVERY, then the differential. The differential must be based on that same full backup, so stop other jobs from taking non-copy-only full backups in between. Taking a new full backup on about 3 Jan keeps the differential small.

## Go/No-Go checkpoints
| Checkpoint | Date | Go only if |
|---|---|---|
| G1 | 28 Dec | Access works, backups verified |
| G2 | 30 Dec | Restore and CHECKDB succeeded |
| G3 | 4 Jan | Testing signed off, cutover rehearsed, rollback owner named |
| G4 | 5 Jan, before repointing | Row counts and totals match |

## Rollback
Before users write to the new DB, point apps back to the old one. After writes, move the new data back first.

## Risks and mitigations
| Risk | Mitigation |
|---|---|
| New server access delayed | Escalate daily, replan if not available 28 Dec |
| Old server disk fills | See the space saver file |
| Holiday availability | Name contacts and approvers now |
| Test apps affect real systems | Disable or redirect jobs, email, integrations |
| Azure cannot reach the DB | Test firewall and network early |
| Test Azure setup differs from production | Confirm where production apps will run and test that connection |
| Differential chain broken | Control backup jobs, verify base before cutover |
