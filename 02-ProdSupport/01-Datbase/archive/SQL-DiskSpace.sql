-- Database file sizes and locations

SELECT DB_NAME(5) AS db, type_desc, physical_name,
       size/128.0/1024 AS size_gb
FROM sys.master_files ORDER BY size DESC;

-- How full each transaction log is
DBCC SQLPERF(LOGSPACE);

-- Recovery model and why a log can't be reused
SELECT name, recovery_model_desc, log_reuse_wait_desc
FROM sys.databases;


SELECT
    database_id,
    name AS DatabaseName
FROM sys.databases
ORDER BY database_id;


SELECT DB_NAME(5) AS db, state_desc, physical_name
FROM sys.master_files
WHERE physical_name LIKE '%[_]old%';



SELECT session_id, login_name, host_name, program_name
FROM sys.dm_exec_sessions
WHERE database_id = 5;

-- Last reads and writes since SQL Server last restarted
SELECT MAX(last_user_seek) AS seek, MAX(last_user_scan) AS scan,
       MAX(last_user_update) AS upd,
       (SELECT sqlserver_start_time FROM sys.dm_os_sys_info) AS since
FROM sys.dm_db_index_usage_stats
WHERE database_id = 5;