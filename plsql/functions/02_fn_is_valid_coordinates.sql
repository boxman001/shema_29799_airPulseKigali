-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_fn_is_valid_coordinates.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, function 2 (VALIDATE): is a GPS position inside the Kigali bounding box?
-- Returns 1 (valid) or 0 (invalid or NULL). The box limits are constants in pkg_airpulse_const.
-- Called from: proc_add_measurement.

CREATE OR REPLACE FUNCTION fn_is_valid_coordinates (
  p_latitude  IN location.latitude%TYPE,
  p_longitude IN location.longitude%TYPE
) RETURN NUMBER IS
BEGIN
  IF p_latitude IS NULL OR p_longitude IS NULL THEN
    RETURN 0;
  END IF;
  IF p_latitude  BETWEEN pkg_airpulse_const.c_min_lat AND pkg_airpulse_const.c_max_lat
     AND p_longitude BETWEEN pkg_airpulse_const.c_min_lon AND pkg_airpulse_const.c_max_lon THEN
    RETURN 1;
  END IF;
  RETURN 0;
EXCEPTION
  WHEN VALUE_ERROR THEN
    RETURN 0;
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'fn_is_valid_coordinates: unexpected error: ' || SQLERRM);
END fn_is_valid_coordinates;
/
SHOW ERRORS
