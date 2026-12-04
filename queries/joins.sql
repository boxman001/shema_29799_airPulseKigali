-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : joins.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Test queries: JOINS
SHOW CON_NAME

-- J1. Readings with their device and trip (3-table join)
SELECT d.serial_number, t.trajectory_no, m.measured_at, m.pm25
FROM   measurement m
JOIN   trajectory t ON t.trajectory_id = m.trajectory_id
JOIN   device d     ON d.device_id = t.device_id
ORDER  BY m.measured_at
FETCH FIRST 10 ROWS ONLY;

-- J2. Readings taken on a major road, with the position (4-table join)
SELECT m.measured_at, l.latitude, l.longitude, u.name AS land_use, m.pm25
FROM   measurement m
JOIN   location l           ON l.location_id = m.location_id
JOIN   location_land_use x  ON x.location_id = l.location_id
JOIN   land_use_type u      ON u.land_use_type_id = x.land_use_type_id
WHERE  u.name = 'major_road'
ORDER  BY m.pm25 DESC
FETCH FIRST 10 ROWS ONLY;

-- J3. LEFT JOIN: devices and how many trips each has (devices with no trip would show 0)
SELECT d.serial_number, COUNT(t.trajectory_id) AS trips
FROM   device d
LEFT   JOIN trajectory t ON t.device_id = d.device_id
GROUP  BY d.serial_number
ORDER  BY trips DESC;
