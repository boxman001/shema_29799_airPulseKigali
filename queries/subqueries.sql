-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : subqueries.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Test queries: SUBQUERIES
SHOW CON_NAME

-- S1. Readings above the overall average (scalar subquery)
SELECT COUNT(*) AS readings_above_average
FROM   measurement
WHERE  pm25 > (SELECT AVG(pm25) FROM measurement);

-- S2. Devices whose average PM2.5 is above the overall average (subquery in HAVING)
SELECT d.serial_number, ROUND(AVG(m.pm25), 2) AS avg_pm25
FROM   measurement m
JOIN   trajectory t ON t.trajectory_id = m.trajectory_id
JOIN   device d     ON d.device_id = t.device_id
GROUP  BY d.serial_number
HAVING AVG(m.pm25) > (SELECT AVG(pm25) FROM measurement)
ORDER  BY avg_pm25 DESC;

-- S3. The reading with the highest PM2.5 and its device (subquery with MAX)
SELECT d.serial_number, m.measured_at, m.pm25
FROM   measurement m
JOIN   trajectory t ON t.trajectory_id = m.trajectory_id
JOIN   device d     ON d.device_id = t.device_id
WHERE  m.pm25 = (SELECT MAX(pm25) FROM measurement);

-- S4. Positions near an industrial area (IN subquery)
SELECT location_id, latitude, longitude, tile_id
FROM   location
WHERE  location_id IN (SELECT x.location_id FROM location_land_use x
                       JOIN land_use_type u ON u.land_use_type_id = x.land_use_type_id
                       WHERE u.name = 'industrial')
FETCH FIRST 10 ROWS ONLY;

-- S5. Trips with more readings than the average trip (correlated-free subquery on a derived table)
SELECT t.trajectory_id, t.trajectory_no, COUNT(*) AS readings
FROM   trajectory t
JOIN   measurement m ON m.trajectory_id = t.trajectory_id
GROUP  BY t.trajectory_id, t.trajectory_no
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM measurement GROUP BY trajectory_id))
ORDER  BY readings DESC
FETCH FIRST 10 ROWS ONLY;
