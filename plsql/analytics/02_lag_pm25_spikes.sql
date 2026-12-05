-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_lag_pm25_spikes.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, window analysis 2: LAG (comparison with the previous row)
-- Business question: inside the longest trip, where did PM2.5 jump the most from one reading
--   to the previous one?
-- Decision supported: a large jump at a position points to a local pollution source (a junction,
--   a factory gate) worth investigating; a jump with no change in position or speed suggests a
--   sensor fault to be excluded from the analysis.
-- Window function: LAG(pm25) OVER (PARTITION BY trip ORDER BY time).

SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

WITH longest_trip AS (
  SELECT trajectory_id
  FROM  (SELECT trajectory_id, COUNT(*) AS n
         FROM   measurement
         GROUP BY trajectory_id
         ORDER BY n DESC)
  WHERE ROWNUM = 1
), changes AS (
  SELECT m.trajectory_id,
         m.measured_at,
         m.pm25,
         LAG(m.pm25) OVER (PARTITION BY m.trajectory_id ORDER BY m.measured_at) AS previous_pm25
  FROM   measurement m
  WHERE  m.trajectory_id = (SELECT trajectory_id FROM longest_trip)
)
SELECT *
FROM  (SELECT trajectory_id,
              TO_CHAR(measured_at, 'YYYY-MM-DD HH24:MI:SS') AS measured_at,
              previous_pm25,
              pm25,
              pm25 - previous_pm25 AS change_pm25
       FROM   changes
       WHERE  previous_pm25 IS NOT NULL
       ORDER BY ABS(pm25 - previous_pm25) DESC)
WHERE ROWNUM <= 15;
