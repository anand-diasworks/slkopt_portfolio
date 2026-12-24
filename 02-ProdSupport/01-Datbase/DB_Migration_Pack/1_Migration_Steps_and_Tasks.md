# DB Migration: Steps and Tasks

Old server is extended to **23 Jan 2027**. Target cutover: **5 Jan 2027**.

## High-level steps
1. Get access to the new server
2. Take and verify backups
3. Prepare the new server
4. Restore a test copy
5. Move apps to the Azure test space and test
6. Go/No-Go, final restore and differential
7. Repoint production, stabilise, retire old server

## Detailed tasks
### Access and discovery
- [ ] RDP and SQL access (firewall, VPN, port, credentials)
- [ ] Confirm version (same or newer), edition, collation
- [ ] List databases, sizes, recovery models, apps and connection strings

### Backups
- [ ] Review existing backup jobs
- [ ] Full backup of every database to storage off the old C: drive, with CHECKSUM and compression
- [ ] RESTORE VERIFYONLY on each backup
- [ ] Back up TDE/backup certificates and private keys
- [ ] Export logins (with SIDs), Agent jobs, linked servers, Database Mail, settings

### New server
- [ ] Separate drives for data, logs, TempDB, backups
- [ ] Memory, parallelism, file growth, service accounts
- [ ] Create logins, linked servers, jobs (disabled)
- [ ] Backups, monitoring, disk alerts

### Test restore
- [ ] Restore databases, record timings
- [ ] DBCC CHECKDB, fix orphaned users
- [ ] Block test jobs and emails from reaching real users

### Cutover
- [ ] Go/No-Go approval
- [ ] Restore the latest full backup WITH NORECOVERY, replacing the test copy
- [ ] Stop apps and jobs
- [ ] Take differential, restore WITH RECOVERY
- [ ] Compare row counts and key totals
- [ ] Repoint apps, smoke test, enable jobs
- [ ] Full backup on the new server

### Close
- [ ] Monitor daily
- [ ] Confirm no connections to the old server
- [ ] Archive old databases, get sign-off, retire
