-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_rank_devices_by_pm25.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, window analysis 1: RANK
-- Business question: which of the 17 sensors measured the most polluted air on average?
-- Decision supported: the top-ranked devices (and the routes they drive) are inspected first;
--   a device far above the rest is either on a polluted route or has a faulty sensor.
-- Window function: RANK() OVER (ORDER BY average DESC); ties share a rank.

SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

SELECT RANK() OVER (ORDER BY AVG(m.pm25) DESC)  AS pollution_rank,
       d.serial_number,
       COUNT(*)                                  AS readings,
       ROUND(AVG(m.pm25), 2)                     AS avg_pm25,
       fn_aqi_category(ROUND(AVG(m.pm25), 2))    AS aqi_category
FROM   measurement m
JOIN   trajectory  t ON t.trajectory_id = m.trajectory_id
JOIN   device      d ON d.device_id     = t.device_id
GROUP BY d.serial_number
ORDER BY pollution_rank;
