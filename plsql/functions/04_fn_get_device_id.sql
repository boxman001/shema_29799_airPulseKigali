-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 04_fn_get_device_id.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, function 4 (LOOK UP): find the device_id of a serial number.
-- Called from: proc_start_trajectory.
-- Raises -20003 when the serial is unknown (or NULL).

CREATE OR REPLACE FUNCTION fn_get_device_id (
  p_serial IN device.serial_number%TYPE
) RETURN device.device_id%TYPE IS
  v_device_id device.device_id%TYPE;
BEGIN
  SELECT device_id
  INTO   v_device_id
  FROM   device
  WHERE  serial_number = TRIM(p_serial);
  RETURN v_device_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN            -- predefined: no row for this serial
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_device_not_found,
      'Device with serial number ' || NVL(p_serial, 'NULL') || ' does not exist. Register it first.');
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'fn_get_device_id: unexpected error: ' || SQLERRM);
END fn_get_device_id;
/
SHOW ERRORS
