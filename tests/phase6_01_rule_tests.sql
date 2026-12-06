-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase6_01_rule_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI tests 1: the weekday / weekend / holiday rule, the triggers and the audit log.
-- The rule depends on today's date, so the script sets a TEST DATE for the session (pkg_airpulse_rules.set_test_date)
-- and then clears it. Test dates used (all in the future of the HOLIDAYS list):
--   2026-12-07 Monday      -> weekday, must be denied
--   2026-12-12 Saturday    -> weekend, not a holiday, must be allowed
--   2026-12-26 Saturday    -> weekend BUT public holiday (Boxing Day), must be denied
-- Test data are rolled back at the end; the AUDIT_LOG rows are NOT rolled back (autonomous transactions),
-- which is exactly what test A1 proves.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time, USER AS connected_as FROM dual;

DECLARE
  c_serial  CONSTANT VARCHAR2(50) := 'SPS30_SN:TEST_P6_0001';
  v_pass    PLS_INTEGER := 0;
  v_fail    PLS_INTEGER := 0;
  v_n       PLS_INTEGER;
  v_log_before PLS_INTEGER;
  v_log_after  PLS_INTEGER;
  v_msg     VARCHAR2(1000);
  v_dev     device.device_id%TYPE;
  v_trip    trajectory.trajectory_id%TYPE;
  v_mid     measurement.measurement_id%TYPE;
  v_trip_no trajectory.trajectory_no%TYPE;

  PROCEDURE record_result (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL);
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 7) || CASE WHEN v_ok THEN 'PASS  ' ELSE 'FAIL  ' END
      || p_desc || ' | expected: ' || NVL(p_expected, 'NULL') || ' | actual: ' || NVL(p_actual, 'NULL'));
  END record_result;

  FUNCTION audit_count RETURN PLS_INTEGER IS
    v PLS_INTEGER;
  BEGIN
    SELECT COUNT(*) INTO v FROM audit_log;
    RETURN v;
  END audit_count;
BEGIN
  ------------------------------------------------------------------ fn_day_status
  DBMS_OUTPUT.PUT_LINE('--- fn_day_status (today = test date 2026-12-12, a Saturday) ---');
  pkg_airpulse_rules.set_test_date(DATE '2026-12-12');
  record_result('D1', 'Saturday 2026-12-12 is a WEEKEND', 'WEEKEND', fn_day_status);
  record_result('D2', 'Monday 2026-12-07 is a WEEKDAY',   'WEEKDAY', fn_day_status(DATE '2026-12-07'));
  record_result('D3', 'Boxing Day Saturday 2026-12-26 is a HOLIDAY (holiday wins over weekend)', 'HOLIDAY', fn_day_status(DATE '2026-12-26'));
  record_result('D4', 'Year end: 2027-01-01 is inside the window (ends 2027-01-31) -> HOLIDAY', 'HOLIDAY', fn_day_status(DATE '2027-01-01'));
  record_result('D5', 'Window end on 2026-12-12 is 2027-01-31', '2027-01-31', TO_CHAR(pkg_airpulse_rules.holiday_window_end, 'YYYY-MM-DD'));
  record_result('D6', 'Labour Day Saturday 2027-05-01 is beyond the window -> not yet a holiday -> WEEKEND', 'WEEKEND', fn_day_status(DATE '2027-05-01'));
  pkg_airpulse_rules.set_test_date(DATE '2027-04-20');
  record_result('D7', 'With today = 2027-04-20 the same day 2027-05-01 is inside the window -> HOLIDAY', 'HOLIDAY', fn_day_status(DATE '2027-05-01'));
  record_result('D8', 'Window end on 2027-04-20 is 2027-05-31', '2027-05-31', TO_CHAR(pkg_airpulse_rules.holiday_window_end, 'YYYY-MM-DD'));

  ------------------------------------------------------------------ weekday: INSERT, UPDATE, DELETE denied
  DBMS_OUTPUT.PUT_LINE('--- Weekday (test date Monday 2026-12-07): INSERT, UPDATE and DELETE are denied ---');
  pkg_airpulse_rules.set_test_date(DATE '2026-12-07');
  BEGIN
    INSERT INTO device (serial_number) VALUES (c_serial);
    record_result('W1', 'INSERT on DEVICE on a weekday is denied', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    v_msg := SQLERRM;
    record_result('W1', 'INSERT on DEVICE on a weekday is denied', '-20101', TO_CHAR(SQLCODE));
  END;
  DBMS_OUTPUT.PUT_LINE('        message shown to the user: ' || v_msg);
  BEGIN
    UPDATE device SET serial_number = serial_number WHERE device_id = (SELECT MIN(device_id) FROM device);
    record_result('W2', 'UPDATE on DEVICE on a weekday is denied', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('W2', 'UPDATE on DEVICE on a weekday is denied', '-20101', TO_CHAR(SQLCODE));
  END;
  BEGIN
    DELETE FROM device WHERE serial_number = 'SPS30_SN:DOES_NOT_EXIST';
    record_result('W3', 'DELETE on DEVICE on a weekday is denied', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('W3', 'DELETE on DEVICE on a weekday is denied', '-20101', TO_CHAR(SQLCODE));
  END;
  BEGIN
    INSERT INTO trajectory (device_id, trajectory_no) VALUES ((SELECT MIN(device_id) FROM device), 99999);
    record_result('W4', 'INSERT on TRAJECTORY on a weekday is denied', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('W4', 'INSERT on TRAJECTORY on a weekday is denied', '-20101', TO_CHAR(SQLCODE));
  END;
  BEGIN
    INSERT INTO measurement (trajectory_id, measured_at, pm25, baseline_15, baseline_day)
    VALUES ((SELECT MIN(trajectory_id) FROM trajectory), DATE '2021-09-30', 10, 10, 10);
    record_result('W5', 'INSERT on MEASUREMENT (compound trigger) on a weekday is denied', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('W5', 'INSERT on MEASUREMENT (compound trigger) on a weekday is denied', '-20101', TO_CHAR(SQLCODE));
  END;
  BEGIN
    UPDATE measurement SET pm25 = pm25 WHERE measurement_id = (SELECT MIN(measurement_id) FROM measurement);
    record_result('W6', 'UPDATE on MEASUREMENT on a weekday is denied', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('W6', 'UPDATE on MEASUREMENT on a weekday is denied', '-20101', TO_CHAR(SQLCODE));
  END;
  BEGIN
    DELETE FROM measurement WHERE measurement_id = -1;
    record_result('W7', 'DELETE on MEASUREMENT on a weekday is denied (even if no row matches)', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('W7', 'DELETE on MEASUREMENT on a weekday is denied (even if no row matches)', '-20101', TO_CHAR(SQLCODE));
  END;
  SELECT COUNT(*) INTO v_n FROM device WHERE serial_number = c_serial;
  record_result('W8', 'The denied INSERT left no row behind', '0', TO_CHAR(v_n));
  BEGIN
    v_dev := NULL;
    proc_register_device(c_serial, v_dev);
    record_result('W9', 'Phase V procedure proc_register_device is denied on a weekday', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('W9', 'Phase V procedure proc_register_device is denied on a weekday', '-20101', TO_CHAR(SQLCODE));
    DBMS_OUTPUT.PUT_LINE('        message shown to the user: ' || SQLERRM);
  END;

  ------------------------------------------------------------------ weekend: allowed
  DBMS_OUTPUT.PUT_LINE('--- Weekend (test date Saturday 2026-12-12): changes are allowed ---');
  pkg_airpulse_rules.set_test_date(DATE '2026-12-12');
  INSERT INTO device (serial_number) VALUES (c_serial) RETURNING device_id INTO v_dev;
  record_result('E1', 'INSERT on DEVICE on a weekend is allowed', 'TRUE', CASE WHEN v_dev IS NOT NULL THEN 'TRUE' ELSE 'FALSE' END);
  UPDATE device SET serial_number = serial_number WHERE device_id = v_dev;
  record_result('E2', 'UPDATE on DEVICE on a weekend is allowed (1 row)', '1', TO_CHAR(SQL%ROWCOUNT));
  v_trip_no := NULL;
  proc_start_trajectory(c_serial, v_trip_no, v_trip);
  proc_add_measurement(v_trip, -1.95, 30.06, 99999, DATE '2021-09-30' + 8/24, 12.5, v_mid);
  record_result('E3', 'INSERT on TRAJECTORY and MEASUREMENT (via Phase V procedures) on a weekend is allowed', 'TRUE',
                CASE WHEN v_mid IS NOT NULL THEN 'TRUE' ELSE 'FALSE' END);
  UPDATE measurement SET pm25 = 20 WHERE measurement_id = v_mid;
  record_result('E4', 'UPDATE on MEASUREMENT on a weekend is allowed (1 row)', '1', TO_CHAR(SQL%ROWCOUNT));
  DELETE FROM measurement WHERE measurement_id = v_mid;
  record_result('E5', 'DELETE on MEASUREMENT on a weekend is allowed (1 row)', '1', TO_CHAR(SQL%ROWCOUNT));

  ------------------------------------------------------------------ holiday on a weekend: denied
  DBMS_OUTPUT.PUT_LINE('--- Holiday (test date Saturday 2026-12-26 = Boxing Day): changes are denied ---');
  pkg_airpulse_rules.set_test_date(DATE '2026-12-26');
  BEGIN
    INSERT INTO device (serial_number) VALUES ('SPS30_SN:TEST_P6_HOLIDAY');
    record_result('H1', 'INSERT on DEVICE on a holiday that falls on a Saturday is denied', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('H1', 'INSERT on DEVICE on a holiday that falls on a Saturday is denied', '-20101', TO_CHAR(SQLCODE));
    DBMS_OUTPUT.PUT_LINE('        message shown to the user: ' || SQLERRM);
  END;
  BEGIN
    INSERT INTO measurement (trajectory_id, measured_at, pm25, baseline_15, baseline_day)
    VALUES (v_trip, DATE '2021-09-30' + 9/24, 10, 10, 10);
    record_result('H2', 'INSERT on MEASUREMENT on a holiday is denied', '-20101', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('H2', 'INSERT on MEASUREMENT on a holiday is denied', '-20101', TO_CHAR(SQLCODE));
  END;

  ------------------------------------------------------------------ audit log
  DBMS_OUTPUT.PUT_LINE('--- Audit log ---');
  v_log_before := audit_count;
  ROLLBACK;                                   -- cancel all test data ...
  v_log_after := audit_count;                 -- ... the audit rows must still be there
  record_result('A1', 'ROLLBACK does not remove audit rows (denied attempts stay saved)', TO_CHAR(v_log_before), TO_CHAR(v_log_after));
  SELECT COUNT(*) INTO v_n FROM device WHERE serial_number = c_serial;
  record_result('A2', 'ROLLBACK did remove the allowed test data (test device is gone)', '0', TO_CHAR(v_n));
  SELECT COUNT(*) INTO v_n FROM audit_log
  WHERE  username = USER AND result = 'DENIED' AND attempt_time > SYSTIMESTAMP - INTERVAL '10' MINUTE;
  record_result('A3', 'At least 9 DENIED rows by this user in the last 10 minutes (W1-W7, W9, H1, H2)', 'TRUE', CASE WHEN v_n >= 9 THEN 'TRUE' ELSE 'FALSE' END);
  SELECT COUNT(*) INTO v_n FROM audit_log
  WHERE  username = USER AND result = 'ALLOWED' AND attempt_time > SYSTIMESTAMP - INTERVAL '10' MINUTE;
  record_result('A4', 'ALLOWED attempts are logged too (at least 5 rows in the last 10 minutes)', 'TRUE', CASE WHEN v_n >= 5 THEN 'TRUE' ELSE 'FALSE' END);
  SELECT COUNT(*) INTO v_n FROM audit_log
  WHERE  username IS NULL OR table_name IS NULL OR operation IS NULL OR result IS NULL;
  record_result('A5', 'No audit row is missing user, table, operation or result', '0', TO_CHAR(v_n));

  pkg_airpulse_rules.clear_test_date;
  DBMS_OUTPUT.PUT_LINE('SUMMARY: ' || v_pass || ' passed, ' || v_fail || ' failed');
EXCEPTION
  WHEN OTHERS THEN
    pkg_airpulse_rules.clear_test_date;
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Test script stopped by an error: ' || SQLERRM);
    DBMS_OUTPUT.PUT_LINE('SUMMARY so far: ' || v_pass || ' passed, ' || v_fail || ' failed');
END;
/

-- The audit rows written by this run (newest first), with the user name:
SELECT audit_id, username, TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS') AS attempt_time, table_name, operation,
       result, TO_CHAR(rule_date, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS rule_date, date_source, day_status, rows_affected
FROM   (SELECT * FROM audit_log ORDER BY audit_id DESC)
WHERE  ROWNUM <= 25
ORDER BY audit_id;
