-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_proc_start_trajectory.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, procedure 2: start a new trip for a device.
--   p_serial        IN     : serial of a registered device
--   p_trajectory_no IN OUT : trip number. Pass NULL to get the next free number for the device;
--                            the number actually used comes back in the same variable.
--   p_trajectory_id OUT    : id of the new trip
-- The procedure does not COMMIT: the calling program decides.

CREATE OR REPLACE PROCEDURE proc_start_trajectory (
  p_serial        IN     device.serial_number%TYPE,
  p_trajectory_no IN OUT trajectory.trajectory_no%TYPE,
  p_trajectory_id OUT    trajectory.trajectory_id%TYPE
) IS
  v_device_id device.device_id%TYPE;
BEGIN
  v_device_id := fn_get_device_id(p_serial);        -- raises -20003 for an unknown serial

  IF p_trajectory_no IS NULL THEN
    SELECT NVL(MAX(trajectory_no), 0) + 1
    INTO   p_trajectory_no
    FROM   trajectory
    WHERE  device_id = v_device_id;
  ELSIF p_trajectory_no <= 0 THEN
    RAISE pkg_airpulse_const.e_invalid_input;
  END IF;

  INSERT INTO trajectory (device_id, trajectory_no)
  VALUES (v_device_id, p_trajectory_no)
  RETURNING trajectory_id INTO p_trajectory_id;
EXCEPTION
  WHEN pkg_airpulse_const.e_invalid_input THEN
    p_trajectory_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_invalid_input,
      'Trip number must be greater than 0 (or NULL to use the next free number).');
  WHEN DUP_VAL_ON_INDEX THEN
    p_trajectory_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_duplicate_trajectory,
      'Trip number ' || p_trajectory_no || ' already exists for this device.');
  WHEN OTHERS THEN
    p_trajectory_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;                                         -- already a clear message (e.g. -20003)
    END IF;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'proc_start_trajectory: unexpected error: ' || SQLERRM);
END proc_start_trajectory;
/
SHOW ERRORS
