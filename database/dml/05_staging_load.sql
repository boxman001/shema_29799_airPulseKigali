-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 05_staging_load.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 7: load the raw file into a staging table.
-- Every staging column is VARCHAR2 (text), so no row can be rejected for a data type reason.
-- The load itself is done by SQL*Loader (control file: stg_kigali.ctl, same folder),
-- because SQL Developer's import wizard is too slow for 505,947 rows.

BEGIN EXECUTE IMMEDIATE 'DROP TABLE stg_kigali PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

CREATE TABLE stg_kigali (
  lat                 VARCHAR2(100),
  lon                 VARCHAR2(100),
  pm25                VARCHAR2(100),
  date_raw            VARCHAR2(100),   -- raw "Date"
  time_raw            VARCHAR2(100),   -- raw "Time"
  device              VARCHAR2(100),
  speed               VARCHAR2(100),
  date_ft             VARCHAR2(100),
  time_ft             VARCHAR2(100),
  datetime_raw        VARCHAR2(100),   -- raw "datetime"
  count_raw           VARCHAR2(100),   -- raw "count" (COUNT is a reserved word)
  time_diff           VARCHAR2(100),
  trajectory_id       VARCHAR2(100),
  baseline_15         VARCHAR2(100),
  baseline_day        VARCHAR2(100),
  pm25_detrended_15   VARCHAR2(100),
  pm25_detrended_day  VARCHAR2(100),
  pm25_detrended_comb VARCHAR2(100),
  tile_id             VARCHAR2(100),
  industrial          VARCHAR2(100),
  major_road          VARCHAR2(100),   -- raw "major.road"
  res_road            VARCHAR2(100)    -- raw "res.road"
) TABLESPACE airpulse_data;

-- NOW RUN THIS IN POWERSHELL (not in SQL Developer), from the repo folder:
--   sqlldr userid=shema_admin/shema@localhost:1521/c_29799_shema_airpulse_db control=database\dml\stg_kigali.ctl log=database\dml\stg_kigali.log
-- If "sqlldr" is not recognised, use the full path:
--   C:\Users\User\Downloads\homes\OraDB21Home1\bin\sqlldr.exe userid=...  (same arguments)
-- Then come back here and run the check below.

SELECT COUNT(*) AS staging_rows FROM stg_kigali;   -- expected: 505947
SELECT * FROM stg_kigali FETCH FIRST 5 ROWS ONLY;
