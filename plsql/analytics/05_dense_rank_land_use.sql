-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 05_dense_rank_land_use.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, window analysis 5: DENSE_RANK
-- Business question: which land-use type (industrial area, major road, residential road) has the
--   highest average PM2.5, and how much worse is it than the best one?
-- Decision supported: the top-ranked land use is where traffic or emission rules and monitoring
--   should be concentrated first; the gap to the best type shows how much improvement is possible.
-- Window functions: DENSE_RANK() OVER (ORDER BY average DESC) and
--   MIN(average) OVER () to compare every type with the cleanest one.

SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

SELECT DENSE_RANK() OVER (ORDER BY AVG(m.pm25) DESC)                  AS pollution_rank,
       lut.name                                                        AS land_use_type,
       COUNT(*)                                                        AS readings,
       ROUND(AVG(m.pm25), 2)                                           AS avg_pm25,
       ROUND(AVG(m.pm25) - MIN(AVG(m.pm25)) OVER (), 2)                AS above_cleanest_type,
       fn_aqi_category(ROUND(AVG(m.pm25), 2))                          AS aqi_category
FROM   measurement       m
JOIN   location_land_use llu ON llu.location_id      = m.location_id
JOIN   land_use_type     lut ON lut.land_use_type_id = llu.land_use_type_id
GROUP BY lut.name
ORDER BY pollution_rank;
