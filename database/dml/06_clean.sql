-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 06_clean.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 8: clean the staging data and record how many rows each step changed.
-- Run after 05_staging_load.sql. Safe to run again.
SET SERVEROUTPUT ON
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

BEGIN EXECUTE IMMEDIATE 'DROP TABLE cleaning_log PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
CREATE TABLE cleaning_log (
  step_no      NUMBER(3),
  step_name    VARCHAR2(120),
  rows_changed NUMBER(12)
) TABLESPACE airpulse_data;

-- Step 1: trim leading and trailing spaces in every text column (counts values changed).
DECLARE
  TYPE t_cols IS TABLE OF VARCHAR2(30);
  v_cols t_cols := t_cols('LAT','LON','PM25','DATE_RAW','TIME_RAW','DEVICE','SPEED','DATE_FT','TIME_FT',
    'DATETIME_RAW','COUNT_RAW','TIME_DIFF','TRAJECTORY_ID','BASELINE_15','BASELINE_DAY','PM25_DETRENDED_15',
    'PM25_DETRENDED_DAY','PM25_DETRENDED_COMB','TILE_ID','INDUSTRIAL','MAJOR_ROAD','RES_ROAD');
  v_total NUMBER := 0;
BEGIN
  FOR i IN 1 .. v_cols.COUNT LOOP
    EXECUTE IMMEDIATE 'UPDATE stg_kigali SET ' || v_cols(i) || ' = TRIM(' || v_cols(i) || ') WHERE '
                      || v_cols(i) || ' <> TRIM(' || v_cols(i) || ')';
    v_total := v_total + SQL%ROWCOUNT;
  END LOOP;
  COMMIT;
  INSERT INTO cleaning_log VALUES (1, 'Trim spaces (values changed, all 22 columns)', v_total);
  COMMIT;
END;
/

-- Step 2: turn "no value" markers (NA, nan, null, -, ...) into real NULLs.
DECLARE
  TYPE t_cols IS TABLE OF VARCHAR2(30);
  v_cols t_cols := t_cols('LAT','LON','PM25','DEVICE','SPEED','DATETIME_RAW','COUNT_RAW','TIME_DIFF',
    'TRAJECTORY_ID','BASELINE_15','BASELINE_DAY','TILE_ID','INDUSTRIAL','MAJOR_ROAD','RES_ROAD');
  v_total NUMBER := 0;
BEGIN
  FOR i IN 1 .. v_cols.COUNT LOOP
    EXECUTE IMMEDIATE 'UPDATE stg_kigali SET ' || v_cols(i) || ' = NULL WHERE LOWER(' || v_cols(i)
                      || ') IN (''na'', ''n/a'', ''nan'', ''null'', ''none'', ''-'', ''--'')';
    v_total := v_total + SQL%ROWCOUNT;
  END LOOP;
  COMMIT;
  INSERT INTO cleaning_log VALUES (2, 'No-value markers set to NULL (values changed)', v_total);
  COMMIT;
END;
/

-- Step 3: merge spelling variants of the device serial (upper case).
DECLARE
  v_before NUMBER; v_after NUMBER; v_changed NUMBER;
BEGIN
  SELECT COUNT(DISTINCT device) INTO v_before FROM stg_kigali;
  UPDATE stg_kigali SET device = UPPER(device) WHERE device <> UPPER(device);
  v_changed := SQL%ROWCOUNT;
  SELECT COUNT(DISTINCT device) INTO v_after FROM stg_kigali;
  INSERT INTO cleaning_log VALUES (3, 'Device serial upper-cased (distinct before ' || v_before || ', after ' || v_after || ')', v_changed);
  COMMIT;
END;
/

-- Step 4: count values that cannot be converted to a number or date.
DECLARE v_bad NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_bad FROM stg_kigali
  WHERE (lat IS NOT NULL AND VALIDATE_CONVERSION(lat AS NUMBER) = 0)
     OR (lon IS NOT NULL AND VALIDATE_CONVERSION(lon AS NUMBER) = 0)
     OR (pm25 IS NOT NULL AND VALIDATE_CONVERSION(pm25 AS NUMBER) = 0)
     OR (datetime_raw IS NOT NULL AND VALIDATE_CONVERSION(datetime_raw AS DATE, 'YYYY-MM-DD"T"HH24:MI:SS"Z"') = 0);
  INSERT INTO cleaning_log VALUES (4, 'Rows with an unconvertible lat/lon/pm25/datetime value', v_bad);
  COMMIT;
END;
/

-- Step 5: convert types into a typed copy of the data (text -> NUMBER and DATE).
BEGIN EXECUTE IMMEDIATE 'DROP TABLE stg_kigali_clean PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
CREATE TABLE stg_kigali_clean TABLESPACE airpulse_data AS
SELECT TO_NUMBER(lat           DEFAULT NULL ON CONVERSION ERROR) AS lat,
       TO_NUMBER(lon           DEFAULT NULL ON CONVERSION ERROR) AS lon,
       TO_NUMBER(pm25          DEFAULT NULL ON CONVERSION ERROR) AS pm25,
       device,
       TO_NUMBER(speed         DEFAULT NULL ON CONVERSION ERROR) AS speed,
       TO_DATE(datetime_raw    DEFAULT NULL ON CONVERSION ERROR, 'YYYY-MM-DD"T"HH24:MI:SS"Z"') AS measured_at,
       TO_NUMBER(count_raw     DEFAULT NULL ON CONVERSION ERROR) AS reading_count,
       TO_NUMBER(time_diff     DEFAULT NULL ON CONVERSION ERROR) AS time_diff,
       TO_NUMBER(trajectory_id DEFAULT NULL ON CONVERSION ERROR) AS trajectory_id,
       TO_NUMBER(baseline_15   DEFAULT NULL ON CONVERSION ERROR) AS baseline_15,
       TO_NUMBER(baseline_day  DEFAULT NULL ON CONVERSION ERROR) AS baseline_day,
       TO_NUMBER(tile_id       DEFAULT NULL ON CONVERSION ERROR) AS tile_id,
       TO_NUMBER(industrial    DEFAULT NULL ON CONVERSION ERROR) AS industrial,
       TO_NUMBER(major_road    DEFAULT NULL ON CONVERSION ERROR) AS major_road,
       TO_NUMBER(res_road      DEFAULT NULL ON CONVERSION ERROR) AS res_road
FROM   stg_kigali;

INSERT INTO cleaning_log SELECT 5, 'Rows converted into typed table stg_kigali_clean', COUNT(*) FROM stg_kigali_clean;
COMMIT;

-- Step 6: speed -1 is a "no value" marker -> NULL; speed above 200 is implausible -> NULL.
DECLARE v_n NUMBER;
BEGIN
  UPDATE stg_kigali_clean SET speed = NULL WHERE speed = -1;
  v_n := SQL%ROWCOUNT;
  INSERT INTO cleaning_log VALUES (6, 'Speed -1 set to NULL', v_n);
  UPDATE stg_kigali_clean SET speed = NULL WHERE speed > 200;
  v_n := SQL%ROWCOUNT;
  INSERT INTO cleaning_log VALUES (7, 'Speed above 200 set to NULL', v_n);
  COMMIT;
END;
/

-- Step 7: land-use flags: missing flag means 0.
DECLARE v_n NUMBER := 0;
BEGIN
  UPDATE stg_kigali_clean SET industrial = 0 WHERE industrial IS NULL;  v_n := v_n + SQL%ROWCOUNT;
  UPDATE stg_kigali_clean SET major_road = 0 WHERE major_road IS NULL;  v_n := v_n + SQL%ROWCOUNT;
  UPDATE stg_kigali_clean SET res_road   = 0 WHERE res_road   IS NULL;  v_n := v_n + SQL%ROWCOUNT;
  INSERT INTO cleaning_log VALUES (8, 'Missing land-use flags set to 0 (values changed)', v_n);
  COMMIT;
END;
/

-- Step 8: remove duplicate readings (same device, trip and time); keep the first.
DECLARE v_n NUMBER;
BEGIN
  DELETE FROM stg_kigali_clean
  WHERE ROWID IN (
    SELECT rid FROM (
      SELECT ROWID AS rid,
             ROW_NUMBER() OVER (PARTITION BY device, trajectory_id, measured_at ORDER BY ROWID) AS rn
      FROM   stg_kigali_clean)
    WHERE rn > 1);
  v_n := SQL%ROWCOUNT;
  INSERT INTO cleaning_log VALUES (9, 'Duplicate readings removed', v_n);
  COMMIT;
END;
/

-- Step 9: remove rows missing a value the tables require.
DECLARE v_n NUMBER;
BEGIN
  DELETE FROM stg_kigali_clean
  WHERE  lat IS NULL OR lon IS NULL OR pm25 IS NULL OR measured_at IS NULL OR device IS NULL
      OR trajectory_id IS NULL OR tile_id IS NULL OR baseline_15 IS NULL OR baseline_day IS NULL;
  v_n := SQL%ROWCOUNT;
  INSERT INTO cleaning_log VALUES (10, 'Rows removed for a missing required value', v_n);
  COMMIT;
END;
/

COLUMN step_name FORMAT A70
SELECT step_no, step_name, rows_changed FROM cleaning_log ORDER BY step_no;
SELECT (SELECT COUNT(*) FROM stg_kigali) AS staging_rows, (SELECT COUNT(*) FROM stg_kigali_clean) AS clean_rows FROM dual;
