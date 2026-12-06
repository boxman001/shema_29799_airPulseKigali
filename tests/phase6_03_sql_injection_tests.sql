-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase6_03_sql_injection_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI tests 3: SQL injection.
-- Step 1 creates a deliberately UNSAFE demo procedure (it builds its SQL by joining text) to prove the attacks
-- are real. Step 2 runs the same attacks against the SAFE procedure proc_search_devices (bind variable +
-- DBMS_ASSERT + white list). Step 3 drops the unsafe demo procedure so it does not stay in the database.
-- Both procedures only read data (SELECT), so the weekday rule does not affect this script.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time, USER AS connected_as FROM dual;

-- Step 1: UNSAFE demo procedure (for the test only) -------------------------------------------------
CREATE OR REPLACE PROCEDURE proc_search_devices_unsafe (
  p_serial IN  VARCHAR2,
  p_result OUT SYS_REFCURSOR
) IS
BEGIN
  OPEN p_result FOR
    'SELECT device_id, serial_number FROM device WHERE serial_number = ''' || p_serial || '''';   -- WRONG on purpose
END proc_search_devices_unsafe;
/

-- Step 2: attacks -----------------------------------------------------------------------------------
DECLARE
  c_real_serial CONSTANT VARCHAR2(50) := 'SPS30_SN:F6FEAD8A526C0870';
  c_attack_or    CONSTANT VARCHAR2(100) := 'x'' OR ''1''=''1';
  c_attack_union CONSTANT VARCHAR2(200) := 'x'' UNION SELECT user_id, username FROM all_users --';
  v_pass    PLS_INTEGER := 0;
  v_fail    PLS_INTEGER := 0;
  v_devices PLS_INTEGER;
  v_rows    PLS_INTEGER;
  v_rc      SYS_REFCURSOR;
  v_id      NUMBER;
  v_text    VARCHAR2(200);

  PROCEDURE record_result (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL);
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 7) || CASE WHEN v_ok THEN 'PASS  ' ELSE 'FAIL  ' END
      || p_desc || ' | expected: ' || NVL(p_expected, 'NULL') || ' | actual: ' || NVL(p_actual, 'NULL'));
  END record_result;

  FUNCTION count_rows (p_cursor IN OUT SYS_REFCURSOR) RETURN PLS_INTEGER IS
    n PLS_INTEGER := 0;
  BEGIN
    LOOP
      FETCH p_cursor INTO v_id, v_text;
      EXIT WHEN p_cursor%NOTFOUND;
      n := n + 1;
    END LOOP;
    CLOSE p_cursor;
    RETURN n;
  END count_rows;
BEGIN
  SELECT COUNT(*) INTO v_devices FROM device;
  DBMS_OUTPUT.PUT_LINE('Devices in the table: ' || v_devices);

  DBMS_OUTPUT.PUT_LINE('--- The attacks WORK against the unsafe procedure (this proves the test is meaningful) ---');
  proc_search_devices_unsafe(c_real_serial, v_rc);
  record_result('S0', 'UNSAFE: a normal search returns 1 device', '1', TO_CHAR(count_rows(v_rc)));
  proc_search_devices_unsafe(c_attack_or, v_rc);
  record_result('S1', 'UNSAFE: x'' OR ''1''=''1  returns ALL devices (attack succeeds)', TO_CHAR(v_devices), TO_CHAR(count_rows(v_rc)));
  proc_search_devices_unsafe(c_attack_union, v_rc);
  v_rows := count_rows(v_rc);
  record_result('S2', 'UNSAFE: UNION attack leaks rows of ALL_USERS (no device is called x)', 'TRUE', CASE WHEN v_rows > 0 THEN 'TRUE' ELSE 'FALSE' END);

  DBMS_OUTPUT.PUT_LINE('--- The same attacks FAIL against the safe procedure proc_search_devices ---');
  proc_search_devices(c_real_serial, 'DEVICE_ID', v_rc);
  record_result('S3', 'SAFE: a normal search returns 1 device', '1', TO_CHAR(count_rows(v_rc)));
  proc_search_devices(c_real_serial, 'serial_number', v_rc);
  record_result('S4', 'SAFE: sorting by serial_number (lower case) works', '1', TO_CHAR(count_rows(v_rc)));
  proc_search_devices(c_attack_or, 'DEVICE_ID', v_rc);
  record_result('S5', 'SAFE: x'' OR ''1''=''1  is only text to compare, 0 devices found', '0', TO_CHAR(count_rows(v_rc)));
  proc_search_devices(c_attack_union, 'DEVICE_ID', v_rc);
  record_result('S6', 'SAFE: UNION attack is only text to compare, 0 rows leaked', '0', TO_CHAR(count_rows(v_rc)));
  BEGIN
    proc_search_devices(c_real_serial, 'serial_number; DROP TABLE device', v_rc);
    record_result('S7', 'SAFE: injection in the ORDER BY argument must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('S7', 'SAFE: injection in the ORDER BY argument must be rejected', '-20007', TO_CHAR(SQLCODE));
    DBMS_OUTPUT.PUT_LINE('        message shown to the user: ' || SQLERRM);
  END;
  BEGIN
    proc_search_devices(c_real_serial, 'DEVICE_ID, (SELECT 1 FROM dual)', v_rc);
    record_result('S8', 'SAFE: sub-query in the ORDER BY argument must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('S8', 'SAFE: sub-query in the ORDER BY argument must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_search_devices(c_real_serial, 'PASSWORD', v_rc);
    record_result('S9', 'SAFE: a valid name that is not on the white list must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('S9', 'SAFE: a valid name that is not on the white list must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;
  SELECT COUNT(*) INTO v_rows FROM user_tables WHERE table_name = 'DEVICE';
  record_result('S10', 'Table DEVICE still exists after the DROP TABLE attempt', '1', TO_CHAR(v_rows));
  SELECT COUNT(*) INTO v_rows FROM device;
  record_result('S11', 'Number of devices unchanged', TO_CHAR(v_devices), TO_CHAR(v_rows));

  DBMS_OUTPUT.PUT_LINE('SUMMARY: ' || v_pass || ' passed, ' || v_fail || ' failed');
END;
/

-- Step 3: remove the unsafe demo procedure ----------------------------------------------------------
DROP PROCEDURE proc_search_devices_unsafe;
SELECT COUNT(*) AS unsafe_procedure_left FROM user_objects WHERE object_name = 'PROC_SEARCH_DEVICES_UNSAFE';
