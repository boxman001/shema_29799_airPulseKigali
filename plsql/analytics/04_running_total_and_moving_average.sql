-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 04_running_total_and_moving_average.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, window analysis 4: RUNNING TOTAL and MOVING AVERAGE
-- Business question: how many readings had been collected by the end of each day, and is the
--   daily average PM2.5 rising or falling when smoothed over 3 days?
-- Decision supported: the running total shows whether data collection is on track (and which days
--   were thin); the 3-day average removes day-to-day noise so a real trend, such as a polluted
--   week, can be told from one bad day.
-- Window functions: SUM(COUNT(*)) OVER (ORDER BY day) and
--   AVG(daily average) OVER (ORDER BY day ROWS BETWEEN 2 PRECEDING AND CURRENT ROW).

SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

SELECT TO_CHAR(TRUNC(measured_at), 'YYYY-MM-DD')                            AS measure_day,
       COUNT(*)                                                             AS readings_that_day,
       SUM(COUNT(*)) OVER (ORDER BY TRUNC(measured_at))                     AS running_total_readings,
       ROUND(AVG(pm25), 2)                                                  AS avg_pm25_day,
       ROUND(AVG(AVG(pm25)) OVER (ORDER BY TRUNC(measured_at)
                                  ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS moving_avg_3_days
FROM   measurement
GROUP BY TRUNC(measured_at)
ORDER BY TRUNC(measured_at);
