-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 07_load_tables.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 9: move the cleaned data into the tables, parent tables first.
-- Run after 06_clean.sql. Run once (running again would break the unique constraints).

-- 1. LAND_USE_TYPE (parent, fixed list)
INSERT INTO land_use_type (name) VALUES ('industrial');
INSERT INTO land_use_type (name) VALUES ('major_road');
INSERT INTO land_use_type (name) VALUES ('res_road');

-- 2. DEVICE (parent)
INSERT INTO device (serial_number)
SELECT DISTINCT device FROM stg_kigali_clean ORDER BY device;

-- 3. TRAJECTORY (child of DEVICE; a trip is the pair device + trip number)
INSERT INTO trajectory (device_id, trajectory_no)
SELECT DISTINCT d.device_id, c.trajectory_id
FROM   stg_kigali_clean c
JOIN   device d ON d.serial_number = c.device;

-- 4. LOCATION (parent; one row per distinct position)
INSERT INTO location (latitude, longitude, tile_id)
SELECT lat, lon, MIN(tile_id)
FROM   stg_kigali_clean
GROUP  BY lat, lon;

-- 5. LOCATION_LAND_USE (junction; one row per position and flag equal to 1)
INSERT INTO location_land_use (location_id, land_use_type_id)
SELECT DISTINCT l.location_id, u.land_use_type_id
FROM   stg_kigali_clean c
JOIN   location l       ON l.latitude = c.lat AND l.longitude = c.lon
JOIN   land_use_type u  ON u.name = 'industrial'
WHERE  c.industrial = 1;

INSERT INTO location_land_use (location_id, land_use_type_id)
SELECT DISTINCT l.location_id, u.land_use_type_id
FROM   stg_kigali_clean c
JOIN   location l       ON l.latitude = c.lat AND l.longitude = c.lon
JOIN   land_use_type u  ON u.name = 'major_road'
WHERE  c.major_road = 1;

INSERT INTO location_land_use (location_id, land_use_type_id)
SELECT DISTINCT l.location_id, u.land_use_type_id
FROM   stg_kigali_clean c
JOIN   location l       ON l.latitude = c.lat AND l.longitude = c.lon
JOIN   land_use_type u  ON u.name = 'res_road'
WHERE  c.res_road = 1;

-- 6. MEASUREMENT (child of TRAJECTORY and LOCATION)
INSERT INTO measurement (trajectory_id, location_id, measured_at, pm25, speed,
                         reading_count, time_diff, baseline_15, baseline_day)
SELECT t.trajectory_id, l.location_id, c.measured_at, c.pm25, c.speed,
       NVL(c.reading_count, 1), c.time_diff, c.baseline_15, c.baseline_day
FROM   stg_kigali_clean c
JOIN   device d     ON d.serial_number = c.device
JOIN   trajectory t ON t.device_id = d.device_id AND t.trajectory_no = c.trajectory_id
JOIN   location l   ON l.latitude = c.lat AND l.longitude = c.lon;

COMMIT;

SELECT 'DEVICE' AS table_name, COUNT(*) AS row_count FROM device
UNION ALL SELECT 'LAND_USE_TYPE', COUNT(*) FROM land_use_type
UNION ALL SELECT 'TRAJECTORY', COUNT(*) FROM trajectory
UNION ALL SELECT 'LOCATION', COUNT(*) FROM location
UNION ALL SELECT 'LOCATION_LAND_USE', COUNT(*) FROM location_land_use
UNION ALL SELECT 'MEASUREMENT', COUNT(*) FROM measurement;
