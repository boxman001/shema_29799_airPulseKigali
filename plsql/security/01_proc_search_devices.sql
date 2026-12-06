-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_proc_search_devices.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI, task 6: SQL injection. This is the only place in the project that builds SQL text at run time
-- (a search whose ORDER BY column is chosen by the caller). Everything else in Phases V and VI is static SQL,
-- where every PL/SQL variable is sent to the database as a bind variable, so it can never change the statement.
-- Protections used here:
--   1. the user's value goes in as a BIND VARIABLE (:b_serial), never concatenated into the text
--   2. the only text that has to be concatenated (the ORDER BY column) is checked with DBMS_ASSERT.SIMPLE_SQL_NAME
--      and then compared with a fixed WHITE LIST of allowed columns
--   3. the procedure returns only two columns of one table, and operators have no direct table privileges
--   p_serial IN   : exact serial number to look for
--   p_order_by IN : DEVICE_ID or SERIAL_NUMBER
--   p_result OUT  : cursor with the matching devices

CREATE OR REPLACE PROCEDURE proc_search_devices (
  p_serial   IN  device.serial_number%TYPE,
  p_order_by IN  VARCHAR2 DEFAULT 'DEVICE_ID',
  p_result   OUT SYS_REFCURSOR
) IS
  c_col_id     CONSTANT VARCHAR2(30) := 'DEVICE_ID';
  c_col_serial CONSTANT VARCHAR2(30) := 'SERIAL_NUMBER';
  e_bad_name   EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_bad_name, -44003);          -- raised by DBMS_ASSERT.SIMPLE_SQL_NAME
  v_order VARCHAR2(30);
BEGIN
  v_order := UPPER(DBMS_ASSERT.SIMPLE_SQL_NAME(TRIM(p_order_by)));   -- ORA-44003 for anything but a plain name
  IF v_order NOT IN (c_col_id, c_col_serial) THEN
    RAISE pkg_airpulse_const.e_invalid_input;                         -- white list
  END IF;

  OPEN p_result FOR
    'SELECT device_id, serial_number FROM device WHERE serial_number = :b_serial ORDER BY ' || v_order
    USING p_serial;
EXCEPTION
  WHEN e_bad_name OR pkg_airpulse_const.e_invalid_input THEN
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_invalid_input,
      'Invalid sort column. Allowed values: ' || c_col_id || ', ' || c_col_serial || '.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'proc_search_devices: unexpected error: ' || SQLERRM);
END proc_search_devices;
/
SHOW ERRORS
