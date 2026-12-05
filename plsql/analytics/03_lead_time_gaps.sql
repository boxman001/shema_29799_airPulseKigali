-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 03_lead_time_gaps.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, window analysis 3: LEAD (comparison with the next row)
-- Business question: where does a device stay silent the longest between a reading and its
--   next reading inside the same trip?
-- Decision supported: long silences show sensor dropouts or GPS loss; the devices with the most
--   large gaps need maintenance, and the time ranges they cover cannot be trusted for averages.
-- Window function: LEAD(measured_at) OVER (PARTITION BY trip ORDER BY time).

SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

SELECT *
FROM  (SELECT t.trajectory_id,
              d.serial_number,
              TO_CHAR(m.measured_at, 'YYYY-MM-DD HH24:MI:SS') AS measured_at,
              TO_CHAR(m.next_at,     'YYYY-MM-DD HH24:MI:SS') AS next_reading_at,
              ROUND((m.next_at - m.measured_at) * 24 * 60, 1)  AS gap_minutes
       FROM  (SELECT trajectory_id,
                     measured_at,
                     LEAD(measured_at) OVER (PARTITION BY trajectory_id ORDER BY measured_at) AS next_at
              FROM   measurement) m
       JOIN  trajectory t ON t.trajectory_id = m.trajectory_id
       JOIN  device     d ON d.device_id     = t.device_id
       WHERE m.next_at IS NOT NULL
       ORDER BY (m.next_at - m.measured_at) DESC)
WHERE ROWNUM <= 15;
