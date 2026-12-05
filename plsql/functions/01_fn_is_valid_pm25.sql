-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_fn_is_valid_pm25.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, function 1 (VALIDATE): is a PM2.5 value inside the allowed range?
-- Returns 1 (valid) or 0 (invalid or NULL). Returns NUMBER, not BOOLEAN, so it can also be
-- used inside SQL, e.g. WHERE fn_is_valid_pm25(pm25) = 0.
-- Called from: proc_add_measurement, proc_correct_pm25, fn_aqi_category.

CREATE OR REPLACE FUNCTION fn_is_valid_pm25 (
  p_pm25 IN measurement.pm25%TYPE
) RETURN NUMBER IS
BEGIN
  IF p_pm25 IS NULL THEN
    RETURN 0;
  END IF;
  IF p_pm25 BETWEEN pkg_airpulse_const.c_pm25_min AND pkg_airpulse_const.c_pm25_max THEN
    RETURN 1;
  END IF;
  RETURN 0;
EXCEPTION
  WHEN VALUE_ERROR THEN            -- predefined: the value could not be treated as a number
    RETURN 0;
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'fn_is_valid_pm25: unexpected error: ' || SQLERRM);
END fn_is_valid_pm25;
/
SHOW ERRORS
