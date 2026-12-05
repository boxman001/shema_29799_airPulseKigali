-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 03_fn_aqi_category.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, function 3 (CALCULATE): turn a PM2.5 value (ug/m3) into an air-quality category.
-- Band limits and category names are constants in pkg_airpulse_const.
-- Called from: pkg_airpulse_ops.refresh_trip_summary, pkg_airpulse_ops.trip_report, analytics queries.
-- Raises -20001 when the value is NULL or outside the valid range.

CREATE OR REPLACE FUNCTION fn_aqi_category (
  p_pm25 IN measurement.pm25%TYPE
) RETURN VARCHAR2 IS
BEGIN
  IF fn_is_valid_pm25(p_pm25) = 0 THEN
    RAISE pkg_airpulse_const.e_invalid_pm25;          -- user-defined exception
  END IF;

  RETURN CASE
           WHEN p_pm25 <= pkg_airpulse_const.c_aqi_good_max            THEN pkg_airpulse_const.c_cat_good
           WHEN p_pm25 <= pkg_airpulse_const.c_aqi_moderate_max        THEN pkg_airpulse_const.c_cat_moderate
           WHEN p_pm25 <= pkg_airpulse_const.c_aqi_sensitive_max       THEN pkg_airpulse_const.c_cat_sensitive
           WHEN p_pm25 <= pkg_airpulse_const.c_aqi_unhealthy_max       THEN pkg_airpulse_const.c_cat_unhealthy
           WHEN p_pm25 <= pkg_airpulse_const.c_aqi_very_unhealthy_max  THEN pkg_airpulse_const.c_cat_very_unhealthy
           ELSE pkg_airpulse_const.c_cat_hazardous
         END;
EXCEPTION
  WHEN pkg_airpulse_const.e_invalid_pm25 THEN
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_invalid_pm25,
      'PM2.5 value ' || NVL(TO_CHAR(p_pm25), 'NULL') || ' is not valid. Allowed range: '
      || pkg_airpulse_const.c_pm25_min || ' to ' || pkg_airpulse_const.c_pm25_max || '.');
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'fn_aqi_category: unexpected error: ' || SQLERRM);
END fn_aqi_category;
/
SHOW ERRORS
