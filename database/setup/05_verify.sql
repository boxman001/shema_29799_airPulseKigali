-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 05_verify.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

SET LINESIZE 200 PAGESIZE 100
COLUMN name FORMAT A30
COLUMN tablespace_name FORMAT A20
COLUMN username FORMAT A15
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SPOOL 05_verify_output.txt

SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;
SHOW USER
SHOW CON_NAME

-- 1. The PDB exists and is open
SELECT name, open_mode FROM v$pdbs;

-- 2. Admin user's default and temporary tablespaces
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'SHEMA_ADMIN';

-- 3. Each tablespace: size, autoextend, maximum size
SELECT tablespace_name, 'DATA' AS file_type, ROUND(bytes/1024/1024) AS size_mb,
       autoextensible, ROUND(maxbytes/1024/1024) AS max_mb
FROM   dba_data_files
WHERE  tablespace_name IN ('AIRPULSE_DATA', 'AIRPULSE_IDX')
UNION ALL
SELECT tablespace_name, 'TEMP', ROUND(bytes/1024/1024),
       autoextensible, ROUND(maxbytes/1024/1024)
FROM   dba_temp_files
WHERE  tablespace_name = 'AIRPULSE_TEMP';

-- Quotas of the admin user
SELECT tablespace_name, max_bytes FROM dba_ts_quotas WHERE username = 'SHEMA_ADMIN';

-- 4. Archive log mode of the database
SELECT name, log_mode FROM v$database;

SPOOL OFF
