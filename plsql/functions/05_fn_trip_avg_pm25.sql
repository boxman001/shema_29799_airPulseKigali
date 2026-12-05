-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 05_fn_trip_avg_pm25.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, function 5 (CALCULATE): average PM2.5 of one trip, rounded to 2 decimals.
-- Returns NULL when the trip exists but has no readings.
-- Called from: pkg_airpulse_ops.trip_report and from SQL queries.
-- Raises -20004 when the trip does not exist.

CREATE OR REPLACE FUNCTION fn_trip_avg_pm25 (
  p_trajectory_id IN trajectory.trajectory_id%TYPE
) RETURN NUMBER IS
  v_trajectory_id trajectory.trajectory_id%TYPE;
  v_avg           NUMBER;
BEGIN
  SELECT trajectory_id
  INTO   v_trajectory_id
  FROM   trajectory
  WHERE  trajectory_id = p_trajectory_id;      -- NO_DATA_FOUND if the trip is unknown

  SELECT ROUND(AVG(pm25), 2)
  INTO   v_avg
  FROM   measurement
  WHERE  trajectory_id = v_trajectory_id;      -- AVG of no rows is NULL, not an error
  RETURN v_avg;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_trajectory_not_found,
      'Trip ' || NVL(TO_CHAR(p_trajectory_id), 'NULL') || ' does not exist.');
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'fn_trip_avg_pm25: unexpected error: ' || SQLERRM);
END fn_trip_avg_pm25;
/
SHOW ERRORS
