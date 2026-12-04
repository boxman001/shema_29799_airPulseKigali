-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : group_by.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Test queries: GROUP BY
SHOW CON_NAME

-- G1. Average PM2.5 per device
SELECT d.serial_number, COUNT(*) AS readings, ROUND(AVG(m.pm25), 2) AS avg_pm25, MAX(m.pm25) AS max_pm25
FROM   measurement m
JOIN   trajectory t ON t.trajectory_id = m.trajectory_id
JOIN   device d     ON d.device_id = t.device_id
GROUP  BY d.serial_number
ORDER  BY avg_pm25 DESC;

-- G2. Average PM2.5 per day
SELECT TRUNC(measured_at) AS reading_day, COUNT(*) AS readings, ROUND(AVG(pm25), 2) AS avg_pm25
FROM   measurement
GROUP  BY TRUNC(measured_at)
ORDER  BY reading_day;

-- G3. Average PM2.5 per land-use type
SELECT u.name AS land_use, COUNT(*) AS readings, ROUND(AVG(m.pm25), 2) AS avg_pm25
FROM   measurement m
JOIN   location_land_use x ON x.location_id = m.location_id
JOIN   land_use_type u     ON u.land_use_type_id = x.land_use_type_id
GROUP  BY u.name
ORDER  BY avg_pm25 DESC;

-- G4. Tiles with more than 1000 readings (HAVING); times are in UTC
SELECT l.tile_id, COUNT(*) AS readings, ROUND(AVG(m.pm25), 2) AS avg_pm25
FROM   measurement m
JOIN   location l ON l.location_id = m.location_id
GROUP  BY l.tile_id
HAVING COUNT(*) > 1000
ORDER  BY avg_pm25 DESC
FETCH FIRST 10 ROWS ONLY;
