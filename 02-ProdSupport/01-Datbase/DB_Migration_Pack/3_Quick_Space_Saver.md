# Quick Space Saver (updated 24 Dec)

## What the figures show
| Drive / folder | Size | Note |
|---|---|---|
| C:\Program Files | 391 GB | Probably includes the SQL data folder (about 333 GB), leaving about 58 GB to check |
| C:\db-bak | 8.46 GB | Can likely move |
| C: other listed folders | about 9 GB | Windows only partly measured |
| C: not accounted for | roughly 75 GB | Estimate: hidden folders, pagefile, unmeasured folders |
| E: | about 182 GB free | Usable for relief |
| D: (System Reserved) | about 117 MB free | Leave alone |

## Do now (with client approval)
1. Confirm E: is a permanent local disk. Create E:\C-drive-backups and give the SQL Server service account write access.
2. Move C:\db-bak into a new subfolder there, after checking no backup job uses the old path. Frees about 8 GB.
3. Back up the _old database (use its exact name), in a quiet period:

```sql
BACKUP DATABASE [xyz@237&6_old]
TO DISK = N'E:\C-drive-backups\xyz_old.bak'
WITH COPY_ONLY, CHECKSUM, STATS = 10;

RESTORE VERIFYONLY
FROM DISK = N'E:\C-drive-backups\xyz_old.bak' WITH CHECKSUM;
```

4. Keep a second copy off this server.
5. Check connections and dependencies, get written sign-off, then take it offline and watch for errors.
6. Bring it back online and drop it. This frees about 59 GB:

```sql
ALTER DATABASE [xyz@237&6_old] SET OFFLINE;
-- after the watch period
ALTER DATABASE [xyz@237&6_old] SET ONLINE;
DROP DATABASE [xyz@237&6_old];
```

## If C: fills before cleanup is done
Add a secondary data or log file on E: (whichever is running out) using ALTER DATABASE ... ADD FILE or ADD LOG FILE. This lets the database keep growing. Include the extra file in the restore plan (WITH MOVE) on the new server.

## The repeated folders on E:
E: has its own Windows, Users and Program Files, so it may be an old installation or a copy of the server. This is not confirmed. Deleting from E: frees nothing on C:, so leave these until the client and DB Mart confirm what they are.

**Checked:** the sys.master_files query returned no rows, so SQL Server has no database or log files on E:. Other things may still use it. Check services:

```powershell
Get-CimInstance Win32_Service | Where-Object PathName -like '*E:\*' |
  Select-Object Name, State, PathName
```

## Check next
- **C:\ViHrwzcVYpfeE:** an unfamiliar random name. Check owner, created date and contents. Do not open or run anything in it. Ask the server or security team if nobody recognises it.
- **C:\Program Files\Microsoft SQL Server:** look in Backup and Log folders for old backups and dumps.
- **Hidden items:**

```powershell
Get-ChildItem C:\ -Force | Select-Object Mode, Name, Length, CreationTime
Get-ChildItem "C:\Program Files" -Recurse -File -Force -ErrorAction SilentlyContinue |
  Sort-Object Length -Descending |
  Select-Object -First 30 FullName, @{n='GB';e={[math]::Round($_.Length/1GB,2)}}
```

## CAUTION - Do not perform
- Delete or move .mdf or .ldf files in use
- Delete from Program Files or Windows by hand
- Shrink the main data file
