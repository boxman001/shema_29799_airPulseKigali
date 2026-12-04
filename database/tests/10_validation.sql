-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 10_validation.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 10: validate the load. Run after 07_load_tables.sql.
SET LINESIZE 200 PAGESIZE 100
COLUMN check_name FORMAT A60
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

-- 1. Row counts: staging against tables
SELECT 'staging rows (stg_kigali)'                 AS check_name, COUNT(*) AS value FROM stg_kigali
UNION ALL SELECT 'clean rows (stg_kigali_clean)',                  COUNT(*) FROM stg_kigali_clean
UNION ALL SELECT 'MEASUREMENT rows (must equal clean rows)',       COUNT(*) FROM measurement
UNION ALL SELECT 'distinct devices in clean data',                 COUNT(DISTINCT device) FROM stg_kigali_clean
UNION ALL SELECT 'DEVICE rows',                                    COUNT(*) FROM device
UNION ALL SELECT 'distinct (device, trip) in clean data',          COUNT(*) FROM (SELECT DISTINCT device, trajectory_id FROM stg_kigali_clean)
UNION ALL SELECT 'TRAJECTORY rows',                                COUNT(*) FROM trajectory
UNION ALL SELECT 'distinct positions in clean data',               COUNT(*) FROM (SELECT DISTINCT lat, lon FROM stg_kigali_clean)
UNION ALL SELECT 'LOCATION rows',                                  COUNT(*) FROM location;

-- Explanation of differences: staging, clean and MEASUREMENT hold one row per reading (equal).
-- DEVICE, TRAJECTORY and LOCATION hold one row per distinct device, trip and position,
-- so they are smaller than the readings. A position can be visited by more than one reading.

-- 2. Land-use links: expected number from the clean data against the loaded rows
SELECT 'expected links (positions with flag = 1)' AS check_name,
       (SELECT COUNT(*) FROM (SELECT DISTINCT lat, lon FROM stg_kigali_clean WHERE industrial = 1))
     + (SELECT COUNT(*) FROM (SELECT DISTINCT lat, lon FROM stg_kigali_clean WHERE major_road = 1))
     + (SELECT COUNT(*) FROM (SELECT DISTINCT lat, lon FROM stg_kigali_clean WHERE res_road = 1)) AS value FROM dual
UNION ALL SELECT 'LOCATION_LAND_USE rows', COUNT(*) FROM location_land_use;

-- 3. Orphans: child rows without a parent (every value must be 0)
SELECT 'trajectory without device'      AS check_name, COUNT(*) AS value FROM trajectory t WHERE NOT EXISTS (SELECT 1 FROM device d WHERE d.device_id = t.device_id)
UNION ALL SELECT 'measurement without trajectory', COUNT(*) FROM measurement m WHERE NOT EXISTS (SELECT 1 FROM trajectory t WHERE t.trajectory_id = m.trajectory_id)
UNION ALL SELECT 'measurement with a missing location', COUNT(*) FROM measurement m WHERE m.location_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM location l WHERE l.location_id = m.location_id)
UNION ALL SELECT 'measurement with NULL location', COUNT(*) FROM measurement WHERE location_id IS NULL
UNION ALL SELECT 'location_land_use without location', COUNT(*) FROM location_land_use x WHERE NOT EXISTS (SELECT 1 FROM location l WHERE l.location_id = x.location_id)
UNION ALL SELECT 'location_land_use without land-use type', COUNT(*) FROM location_land_use x WHERE NOT EXISTS (SELECT 1 FROM land_use_type u WHERE u.land_use_type_id = x.land_use_type_id);

-- 4. Each position had exactly one tile in the source data (LOCATION took MIN(tile_id))
SELECT 'positions with more than one tile_id' AS check_name, COUNT(*) AS value
FROM  (SELECT lat, lon FROM stg_kigali_clean GROUP BY lat, lon HAVING MIN(tile_id) <> MAX(tile_id));

-- 5. All table constraints still ENABLED and VALIDATED
-- Type O is the WITH READ ONLY marker of the view vw_location_land_use (not a table constraint),
-- so it is excluded from the count and shown on its own.
SELECT constraint_type, status, validated, COUNT(*) AS total
FROM   user_constraints WHERE constraint_type <> 'O'
GROUP  BY constraint_type, status, validated ORDER BY 1;
SELECT COUNT(*) AS constraints_not_enabled_or_not_validated
FROM   user_constraints
WHERE  constraint_type <> 'O' AND (status <> 'ENABLED' OR validated <> 'VALIDATED');
SELECT constraint_name, constraint_type, table_name AS view_name, status
FROM   user_constraints WHERE constraint_type = 'O';
SELECT COUNT(*) AS system_generated_constraint_names
FROM   user_constraints WHERE constraint_name LIKE 'SYS_C%';

-- 6. Row count of every table
SELECT 'DEVICE' AS table_name, COUNT(*) AS row_count FROM device
UNION ALL SELECT 'LAND_USE_TYPE', COUNT(*) FROM land_use_type
UNION ALL SELECT 'TRAJECTORY', COUNT(*) FROM trajectory
UNION ALL SELECT 'LOCATION', COUNT(*) FROM location
UNION ALL SELECT 'LOCATION_LAND_USE', COUNT(*) FROM location_land_use
UNION ALL SELECT 'MEASUREMENT', COUNT(*) FROM measurement;
