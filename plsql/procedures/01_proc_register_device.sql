-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_proc_register_device.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, procedure 1: register a sensor. If the serial already exists, its device_id is returned
-- and nothing is inserted (so calling it twice is safe).
--   p_serial    IN  : serial number, must start with the SPS30 prefix
--   p_device_id OUT : id of the new or existing device
-- The procedure does not COMMIT: the calling program decides (see plsql/README.md, question 5).

CREATE OR REPLACE PROCEDURE proc_register_device (
  p_serial    IN  device.serial_number%TYPE,
  p_device_id OUT device.device_id%TYPE
) IS
  v_serial device.serial_number%TYPE;
BEGIN
  v_serial := TRIM(p_serial);     -- VALUE_ERROR here if p_serial is longer than the column

  IF v_serial IS NULL
     OR SUBSTR(v_serial, 1, LENGTH(pkg_airpulse_const.c_serial_prefix)) <> pkg_airpulse_const.c_serial_prefix THEN
    RAISE pkg_airpulse_const.e_invalid_input;
  END IF;

  BEGIN
    SELECT device_id INTO p_device_id FROM device WHERE serial_number = v_serial;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN        -- not registered yet: insert it
      INSERT INTO device (serial_number) VALUES (v_serial)
      RETURNING device_id INTO p_device_id;
  END;
EXCEPTION
  WHEN pkg_airpulse_const.e_invalid_input THEN
    p_device_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_invalid_input,
      'Serial number must start with ' || pkg_airpulse_const.c_serial_prefix || ' and cannot be empty.');
  WHEN VALUE_ERROR THEN
    p_device_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_invalid_input,
      'Serial number is longer than the column allows.');
  WHEN DUP_VAL_ON_INDEX THEN       -- another session inserted the same serial a moment ago
    SELECT device_id INTO p_device_id FROM device WHERE serial_number = v_serial;
  WHEN OTHERS THEN
    p_device_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;                                         -- keep clear messages such as -20101 (rule) unchanged
    END IF;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'proc_register_device: unexpected error: ' || SQLERRM);
END proc_register_device;
/
SHOW ERRORS
