-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 03_proc_add_measurement.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, procedure 3: store one sensor reading. It may need two inserts (a new LOCATION row,
-- then the MEASUREMENT row) that must succeed or fail as ONE unit: a SAVEPOINT is set at the
-- start and every failure rolls back to it, so no orphan location is left behind.
--   p_trajectory_id IN  : trip the reading belongs to
--   p_latitude, p_longitude, p_tile_id IN : position (tile_id only used when the position is new)
--   p_measured_at, p_pm25 IN : time and PM2.5 value
--   p_speed IN (optional)    : -1 (the raw "no value" marker) is stored as NULL
--   p_baseline_15, p_baseline_day IN (optional) : default to the PM2.5 value itself when not given
--   p_measurement_id OUT : id of the new reading (NULL when it failed)
-- The procedure does not COMMIT: the calling program decides.

CREATE OR REPLACE PROCEDURE proc_add_measurement (
  p_trajectory_id  IN  trajectory.trajectory_id%TYPE,
  p_latitude       IN  location.latitude%TYPE,
  p_longitude      IN  location.longitude%TYPE,
  p_tile_id        IN  location.tile_id%TYPE,
  p_measured_at    IN  measurement.measured_at%TYPE,
  p_pm25           IN  measurement.pm25%TYPE,
  p_measurement_id OUT measurement.measurement_id%TYPE,
  p_speed          IN  measurement.speed%TYPE        DEFAULT NULL,
  p_baseline_15    IN  measurement.baseline_15%TYPE  DEFAULT NULL,
  p_baseline_day   IN  measurement.baseline_day%TYPE DEFAULT NULL
) IS
  v_trajectory_id trajectory.trajectory_id%TYPE;
  v_location_id   location.location_id%TYPE;
  v_speed         measurement.speed%TYPE;
  v_code          PLS_INTEGER;
  v_msg           VARCHAR2(4000);

  -- Undo everything this call did, clear the OUT parameter, then raise the user message.
  PROCEDURE fail (p_code IN PLS_INTEGER, p_text IN VARCHAR2) IS
  BEGIN
    ROLLBACK TO SAVEPOINT sp_add_measurement;
    p_measurement_id := NULL;
    RAISE_APPLICATION_ERROR(p_code, p_text);
  END fail;
BEGIN
  SAVEPOINT sp_add_measurement;

  -- 1. Validate the inputs --------------------------------------------------
  IF fn_is_valid_pm25(p_pm25) = 0 THEN
    RAISE pkg_airpulse_const.e_invalid_pm25;
  END IF;
  IF fn_is_valid_coordinates(p_latitude, p_longitude) = 0 THEN
    RAISE pkg_airpulse_const.e_invalid_coordinates;
  END IF;
  IF p_measured_at IS NULL
     OR p_measured_at < pkg_airpulse_const.c_min_measured_at
     OR p_measured_at > SYSDATE THEN
    RAISE pkg_airpulse_const.e_invalid_input;
  END IF;
  IF p_speed IS NULL OR p_speed = pkg_airpulse_const.c_speed_no_value THEN
    v_speed := NULL;
  ELSIF p_speed < 0 THEN
    RAISE pkg_airpulse_const.e_invalid_input;
  ELSE
    v_speed := p_speed;
  END IF;

  -- 2. The trip must exist --------------------------------------------------
  SELECT trajectory_id INTO v_trajectory_id
  FROM   trajectory
  WHERE  trajectory_id = p_trajectory_id;            -- NO_DATA_FOUND if unknown

  -- 3. Find the position, or create it ---------------------------------------
  BEGIN
    SELECT location_id INTO v_location_id
    FROM   location
    WHERE  latitude = p_latitude AND longitude = p_longitude;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      INSERT INTO location (latitude, longitude, tile_id)
      VALUES (p_latitude, p_longitude, p_tile_id)
      RETURNING location_id INTO v_location_id;
  END;

  -- 4. Store the reading ---------------------------------------------------
  INSERT INTO measurement
         (trajectory_id, location_id, measured_at, pm25, speed, baseline_15, baseline_day)
  VALUES (v_trajectory_id, v_location_id, p_measured_at, p_pm25, v_speed,
          NVL(p_baseline_15, p_pm25), NVL(p_baseline_day, p_pm25))
  RETURNING measurement_id INTO p_measurement_id;
EXCEPTION
  WHEN pkg_airpulse_const.e_invalid_pm25 THEN
    fail(pkg_airpulse_const.c_err_invalid_pm25,
         'PM2.5 value ' || NVL(TO_CHAR(p_pm25), 'NULL') || ' is not valid. Allowed range: '
         || pkg_airpulse_const.c_pm25_min || ' to ' || pkg_airpulse_const.c_pm25_max || '.');
  WHEN pkg_airpulse_const.e_invalid_coordinates THEN
    fail(pkg_airpulse_const.c_err_invalid_coordinates,
         'Position (' || NVL(TO_CHAR(p_latitude), 'NULL') || ', ' || NVL(TO_CHAR(p_longitude), 'NULL')
         || ') is outside the Kigali area.');
  WHEN pkg_airpulse_const.e_invalid_input THEN
    fail(pkg_airpulse_const.c_err_invalid_input,
         'Invalid time or speed: the time must be between '
         || TO_CHAR(pkg_airpulse_const.c_min_measured_at, pkg_airpulse_const.c_ts_format)
         || ' and now, and the speed cannot be negative (except the no-value marker '
         || pkg_airpulse_const.c_speed_no_value || ').');
  WHEN NO_DATA_FOUND THEN
    fail(pkg_airpulse_const.c_err_trajectory_not_found,
         'Trip ' || NVL(TO_CHAR(p_trajectory_id), 'NULL') || ' does not exist.');
  WHEN DUP_VAL_ON_INDEX THEN
    fail(pkg_airpulse_const.c_err_duplicate_measurement,
         'A reading for trip ' || p_trajectory_id || ' at '
         || TO_CHAR(p_measured_at, pkg_airpulse_const.c_ts_format) || ' already exists.');
  WHEN OTHERS THEN
    v_code := SQLCODE;
    v_msg  := SQLERRM;
    ROLLBACK TO SAVEPOINT sp_add_measurement;
    p_measurement_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;                                         -- keep clear messages such as -20101 (rule) unchanged
    END IF;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'proc_add_measurement: unexpected error ' || v_code || ': ' || v_msg);
END proc_add_measurement;
/
SHOW ERRORS
