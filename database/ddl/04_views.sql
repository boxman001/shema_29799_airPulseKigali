-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 04_views.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 6: three views, each queried to show the result.
-- Run after the data is loaded.

-- 1. Reporting view: joins four tables into one readable result.
CREATE OR REPLACE VIEW vw_measurement_report AS
SELECT d.serial_number,
       t.trajectory_no,
       m.measured_at,
       l.latitude,
       l.longitude,
       l.tile_id,
       m.pm25
FROM   measurement m
JOIN   trajectory  t ON t.trajectory_id = m.trajectory_id
JOIN   device      d ON d.device_id     = t.device_id
LEFT   JOIN location l ON l.location_id = m.location_id;

-- 2. Summary view: totals per day (GROUP BY).
CREATE OR REPLACE VIEW vw_daily_pm25_summary AS
SELECT TRUNC(measured_at)  AS reading_day,
       COUNT(*)            AS readings,
       ROUND(AVG(pm25), 2) AS avg_pm25,
       MIN(pm25)           AS min_pm25,
       MAX(pm25)           AS max_pm25
FROM   measurement
GROUP  BY TRUNC(measured_at);

-- 3. Protected view: positions with their land-use type, WITH READ ONLY.
-- READ ONLY was chosen because this view only reports; changes must go through the base tables.
-- The read-only constraint is named (ro_vw_location_land_use) instead of getting a SYS_C name.
BEGIN EXECUTE IMMEDIATE 'DROP VIEW vw_location_land_use'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
CREATE VIEW vw_location_land_use AS
SELECT l.location_id, l.latitude, l.longitude, l.tile_id, u.name AS land_use
FROM   location l
JOIN   location_land_use x ON x.location_id = l.location_id
JOIN   land_use_type     u ON u.land_use_type_id = x.land_use_type_id
WITH READ ONLY CONSTRAINT ro_vw_location_land_use;

-- Query each view
SELECT * FROM vw_measurement_report   FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_daily_pm25_summary   ORDER BY reading_day;
SELECT * FROM vw_location_land_use    FETCH FIRST 10 ROWS ONLY;
