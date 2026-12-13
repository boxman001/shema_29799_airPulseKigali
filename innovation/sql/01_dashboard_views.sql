-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_dashboard_views.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VII innovation: Power BI analytics dashboard. Step 1: the views the dashboard reads.
-- The dashboard never reads the base tables: it reads these views only (read-only, aggregated).
-- Air-quality bands are the US EPA PM2.5 bands already used in pkg_airpulse_const / fn_aqi_category:
--   Good <= 9.0, Moderate <= 35.4, Unhealthy for Sensitive <= 55.4, Unhealthy <= 125.4, Very Unhealthy <= 225.4.
-- To keep the views fast on 505,947 rows, the category is worked out on the aggregated value, not row by row.

SHOW CON_NAME

-- Alert threshold used by the views (PM2.5 above this = unhealthy for sensitive groups)
CREATE OR REPLACE VIEW vw_dash_kpi AS
SELECT COUNT(*)                                              AS total_readings,
       COUNT(DISTINCT t.device_id)                           AS devices,
       COUNT(DISTINCT m.trajectory_id)                       AS trips,
       ROUND(AVG(m.pm25), 2)                                 AS avg_pm25,
       MAX(m.pm25)                                           AS max_pm25,
       ROUND(100 * AVG(CASE WHEN m.pm25 > 35.4 THEN 1 ELSE 0 END), 2) AS pct_readings_unhealthy,
       MIN(m.measured_at)                                    AS first_reading,
       MAX(m.measured_at)                                    AS last_reading
FROM   measurement m
JOIN   trajectory  t ON t.trajectory_id = m.trajectory_id
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_dash_daily AS
SELECT TRUNC(measured_at)                                    AS reading_day,
       TO_CHAR(TRUNC(measured_at), 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS weekday,
       COUNT(*)                                              AS readings,
       ROUND(AVG(pm25), 2)                                   AS avg_pm25,
       MAX(pm25)                                             AS max_pm25,
       ROUND(100 * AVG(CASE WHEN pm25 > 35.4 THEN 1 ELSE 0 END), 2) AS pct_unhealthy,
       CASE WHEN AVG(pm25) <= 9.0   THEN 'Good'
            WHEN AVG(pm25) <= 35.4  THEN 'Moderate'
            WHEN AVG(pm25) <= 55.4  THEN 'Unhealthy for Sensitive'
            WHEN AVG(pm25) <= 125.4 THEN 'Unhealthy'
            WHEN AVG(pm25) <= 225.4 THEN 'Very Unhealthy'
            ELSE 'Hazardous' END                             AS aqi_category
FROM   measurement
GROUP  BY TRUNC(measured_at)
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_dash_hourly AS
SELECT TO_NUMBER(TO_CHAR(measured_at, 'HH24'))               AS hour_of_day,
       COUNT(*)                                              AS readings,
       ROUND(AVG(pm25), 2)                                   AS avg_pm25,
       ROUND(100 * AVG(CASE WHEN pm25 > 35.4 THEN 1 ELSE 0 END), 2) AS pct_unhealthy
FROM   measurement
GROUP  BY TO_NUMBER(TO_CHAR(measured_at, 'HH24'))
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_dash_land_use AS
SELECT u.name                                                AS land_use,
       COUNT(*)                                              AS readings,
       ROUND(AVG(m.pm25), 2)                                 AS avg_pm25,
       ROUND(100 * AVG(CASE WHEN m.pm25 > 35.4 THEN 1 ELSE 0 END), 2) AS pct_unhealthy,
       DENSE_RANK() OVER (ORDER BY AVG(m.pm25) DESC)         AS pollution_rank
FROM   measurement m
JOIN   location_land_use x ON x.location_id = m.location_id
JOIN   land_use_type     u ON u.land_use_type_id = x.land_use_type_id
GROUP  BY u.name
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_dash_device AS
SELECT d.serial_number,
       COUNT(DISTINCT t.trajectory_id)                       AS trips,
       COUNT(*)                                              AS readings,
       ROUND(AVG(m.pm25), 2)                                 AS avg_pm25,
       MAX(m.pm25)                                           AS max_pm25,
       RANK() OVER (ORDER BY AVG(m.pm25) DESC)               AS pollution_rank
FROM   measurement m
JOIN   trajectory  t ON t.trajectory_id = m.trajectory_id
JOIN   device      d ON d.device_id     = t.device_id
GROUP  BY d.serial_number
WITH READ ONLY;

-- Map: one point per map tile (average position and average PM2.5), so Power BI draws a few thousand points, not 500,000
CREATE OR REPLACE VIEW vw_dash_map AS
SELECT l.tile_id,
       ROUND(AVG(l.latitude), 5)                             AS latitude,
       ROUND(AVG(l.longitude), 5)                            AS longitude,
       COUNT(*)                                              AS readings,
       ROUND(AVG(m.pm25), 2)                                 AS avg_pm25
FROM   measurement m
JOIN   location    l ON l.location_id = m.location_id
GROUP  BY l.tile_id
WITH READ ONLY;

-- Security monitoring tile: what the rule engine did (no user data other than the account name)
CREATE OR REPLACE VIEW vw_dash_audit AS
SELECT TRUNC(attempt_time)  AS attempt_day,
       username, table_name, operation, result, day_status,
       COUNT(*)             AS attempts
FROM   audit_log
GROUP  BY TRUNC(attempt_time), username, table_name, operation, result, day_status
WITH READ ONLY;

-- Check each view
SELECT * FROM vw_dash_kpi;
SELECT * FROM vw_dash_daily    ORDER BY reading_day FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_dash_hourly   ORDER BY hour_of_day;
SELECT * FROM vw_dash_land_use ORDER BY pollution_rank;
SELECT * FROM vw_dash_device   ORDER BY pollution_rank FETCH FIRST 5 ROWS ONLY;
SELECT COUNT(*) AS map_points FROM vw_dash_map;
SELECT * FROM vw_dash_audit    ORDER BY attempt_day DESC FETCH FIRST 5 ROWS ONLY;
