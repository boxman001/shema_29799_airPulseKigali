-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase5_02_procedure_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V tests 2: the 5 procedures. Every test prints: id, PASS/FAIL, description, expected, actual.
-- N = normal input, E = edge case on a business boundary, I = invalid input that must be rejected.
-- The script creates temporary test rows and ends with ROLLBACK, so permanent data is unchanged.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

DECLARE
  c_serial   CONSTANT VARCHAR2(50) := 'SPS30_SN:TEST_PROC_0001';
  c_t0       CONSTANT DATE := DATE '2021-09-01' + 8/24;      -- 2021-09-01 08:00:00
  v_pass     PLS_INTEGER := 0;
  v_fail     PLS_INTEGER := 0;
  v_dev1     device.device_id%TYPE;
  v_dev2     device.device_id%TYPE;
  v_trip_no  trajectory.trajectory_no%TYPE;
  v_trip     trajectory.trajectory_id%TYPE;
  v_trip_b   trajectory.trajectory_id%TYPE;
  v_mid      measurement.measurement_id%TYPE;
  v_mid2     measurement.measurement_id%TYPE;
  v_mid3     measurement.measurement_id%TYPE;
  v_pm25     measurement.pm25%TYPE;
  v_loc_a    PLS_INTEGER;
  v_loc_b    PLS_INTEGER;
  v_n        PLS_INTEGER;
  v_speed    measurement.speed%TYPE;
  v_base     measurement.baseline_15%TYPE;

  PROCEDURE record_result (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL);
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 7) || CASE WHEN v_ok THEN 'PASS  ' ELSE 'FAIL  ' END
      || p_desc || ' | expected: ' || NVL(p_expected, 'NULL') || ' | actual: ' || NVL(p_actual, 'NULL'));
  END record_result;
BEGIN
  ---------------------------------------------------------------- proc_register_device
  DBMS_OUTPUT.PUT_LINE('--- proc_register_device ---');
  proc_register_device(c_serial, v_dev1);
  record_result('P1-N1', 'N: new serial gets a device_id', 'TRUE', CASE WHEN v_dev1 IS NOT NULL THEN 'TRUE' ELSE 'FALSE' END);
  proc_register_device(c_serial, v_dev2);
  record_result('P1-N2', 'N: same serial again returns the same id (no duplicate)', TO_CHAR(v_dev1), TO_CHAR(v_dev2));
  proc_register_device('   ' || c_serial || '   ', v_dev2);
  record_result('P1-E1', 'E: serial with spaces around it is trimmed, same id', TO_CHAR(v_dev1), TO_CHAR(v_dev2));
  SELECT COUNT(*) INTO v_n FROM device WHERE serial_number = c_serial;
  record_result('P1-E2', 'E: only one row exists for the test serial', '1', TO_CHAR(v_n));
  BEGIN
    proc_register_device(NULL, v_dev2);
    record_result('P1-I1', 'I: NULL serial must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P1-I1', 'I: NULL serial must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_register_device('ABC123', v_dev2);
    record_result('P1-I2', 'I: serial without the SPS30 prefix must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P1-I2', 'I: serial without the SPS30 prefix must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_register_device('SPS30_SN:' || RPAD('X', 60, 'X'), v_dev2);
    record_result('P1-I3', 'I: serial longer than the column must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P1-I3', 'I: serial longer than the column must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;

  ---------------------------------------------------------------- proc_start_trajectory
  DBMS_OUTPUT.PUT_LINE('--- proc_start_trajectory ---');
  v_trip_no := NULL;
  proc_start_trajectory(c_serial, v_trip_no, v_trip);
  record_result('P2-N1', 'N: NULL trip number becomes 1 for a new device (IN OUT)', '1', TO_CHAR(v_trip_no));
  v_trip_no := NULL;
  proc_start_trajectory(c_serial, v_trip_no, v_trip_b);
  record_result('P2-N2', 'N: next NULL request becomes 2', '2', TO_CHAR(v_trip_no));
  v_trip_no := 10;
  proc_start_trajectory(c_serial, v_trip_no, v_trip_b);
  record_result('P2-E1', 'E: explicit number 10 is kept', '10', TO_CHAR(v_trip_no));
  BEGIN
    v_trip_no := 10;
    proc_start_trajectory(c_serial, v_trip_no, v_trip_b);
    record_result('P2-I1', 'I: trip number 10 twice must be rejected', '-20008', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P2-I1', 'I: trip number 10 twice must be rejected', '-20008', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_trip_no := 0;
    proc_start_trajectory(c_serial, v_trip_no, v_trip_b);
    record_result('P2-I2', 'I: trip number 0 must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P2-I2', 'I: trip number 0 must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_trip_no := NULL;
    proc_start_trajectory('SPS30_SN:DOES_NOT_EXIST', v_trip_no, v_trip_b);
    record_result('P2-I3', 'I: unknown device must be rejected', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P2-I3', 'I: unknown device must be rejected', '-20003', TO_CHAR(SQLCODE));
  END;

  ---------------------------------------------------------------- proc_add_measurement
  DBMS_OUTPUT.PUT_LINE('--- proc_add_measurement ---');
  SELECT COUNT(*) INTO v_loc_a FROM location;
  proc_add_measurement(v_trip, -1.95, 30.06, 99999, c_t0, 35.5, v_mid, p_speed => -1);
  record_result('P3-N1', 'N: valid reading stored, id returned', 'TRUE', CASE WHEN v_mid IS NOT NULL THEN 'TRUE' ELSE 'FALSE' END);
  SELECT COUNT(*) INTO v_loc_b FROM location;
  record_result('P3-N2', 'N: new position created one LOCATION row', TO_CHAR(v_loc_a + 1), TO_CHAR(v_loc_b));
  SELECT speed, baseline_15 INTO v_speed, v_base FROM measurement WHERE measurement_id = v_mid;
  record_result('P3-E1', 'E: speed -1 (no-value marker) is stored as NULL', NULL, TO_CHAR(v_speed));
  record_result('P3-E2', 'E: missing baseline defaults to the PM2.5 value', '35.5', TO_CHAR(v_base));
  proc_add_measurement(v_trip, -1.95, 30.06, 99999, c_t0 + 5/86400, 0, v_mid2, p_speed => 0);
  SELECT COUNT(*) INTO v_loc_a FROM location;
  record_result('P3-E3', 'E: same position reuses the LOCATION row; pm25 = 0 and speed = 0 accepted', TO_CHAR(v_loc_b), TO_CHAR(v_loc_a));
  proc_add_measurement(v_trip, -1.95, 30.06, 99999, c_t0 + 10/86400, 1000, v_mid3);
  record_result('P3-E4', 'E: pm25 = 1000 (upper limit) accepted', 'TRUE', CASE WHEN v_mid3 IS NOT NULL THEN 'TRUE' ELSE 'FALSE' END);
  proc_add_measurement(v_trip, -1.95, 30.06, 99999, pkg_airpulse_const.c_min_measured_at, 20, v_mid3);
  record_result('P3-E5', 'E: time exactly on the first allowed date accepted', 'TRUE', CASE WHEN v_mid3 IS NOT NULL THEN 'TRUE' ELSE 'FALSE' END);
  BEGIN
    proc_add_measurement(v_trip, -1.95, 30.06, 99999, c_t0 + 20/86400, 1000.01, v_mid3);
    record_result('P3-I1', 'I: pm25 1000.01 must be rejected', '-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P3-I1', 'I: pm25 1000.01 must be rejected', '-20001', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_add_measurement(v_trip, -1.95, 30.06, 99999, c_t0 + 20/86400, NULL, v_mid3);
    record_result('P3-I2', 'I: NULL pm25 must be rejected', '-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P3-I2', 'I: NULL pm25 must be rejected', '-20001', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_add_measurement(v_trip, 10.0, 30.06, 99999, c_t0 + 20/86400, 20, v_mid3);
    record_result('P3-I3', 'I: position outside Kigali must be rejected', '-20002', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P3-I3', 'I: position outside Kigali must be rejected', '-20002', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_add_measurement(-1, -1.95, 30.06, 99999, c_t0 + 20/86400, 20, v_mid3);
    record_result('P3-I4', 'I: unknown trip must be rejected', '-20004', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P3-I4', 'I: unknown trip must be rejected', '-20004', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_add_measurement(v_trip, -1.95, 30.06, 99999, c_t0, 20, v_mid3);
    record_result('P3-I5', 'I: second reading at the same time must be rejected', '-20005', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P3-I5', 'I: second reading at the same time must be rejected', '-20005', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_add_measurement(v_trip, -1.95, 30.06, 99999, DATE '2020-12-31', 20, v_mid3);
    record_result('P3-I6', 'I: time before the first allowed date must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P3-I6', 'I: time before the first allowed date must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_add_measurement(v_trip, -1.95, 30.06, 99999, SYSDATE + 1, 20, v_mid3);
    record_result('P3-I7', 'I: time in the future must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P3-I7', 'I: time in the future must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_add_measurement(v_trip, -1.95, 30.06, 99999, c_t0 + 20/86400, 20, v_mid3, p_speed => -5);
    record_result('P3-I8', 'I: speed -5 must be rejected', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P3-I8', 'I: speed -5 must be rejected', '-20007', TO_CHAR(SQLCODE));
  END;

  ---------------------------------------------------------------- proc_correct_pm25
  DBMS_OUTPUT.PUT_LINE('--- proc_correct_pm25 ---');
  v_pm25 := 12.345;
  proc_correct_pm25(v_mid, v_pm25);
  record_result('P4-N1', 'N: 12.345 is stored rounded to 2 decimals and returned (IN OUT)', '12.35', TO_CHAR(v_pm25));
  v_pm25 := 0;
  proc_correct_pm25(v_mid, v_pm25);
  record_result('P4-E1', 'E: 0 (lower limit) accepted', '0', TO_CHAR(v_pm25));
  v_pm25 := 1000;
  proc_correct_pm25(v_mid, v_pm25);
  record_result('P4-E2', 'E: 1000 (upper limit) accepted', '1000', TO_CHAR(v_pm25));
  BEGIN
    v_pm25 := 1000.01;
    proc_correct_pm25(v_mid, v_pm25);
    record_result('P4-I1', 'I: 1000.01 must be rejected', '-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P4-I1', 'I: 1000.01 must be rejected', '-20001', TO_CHAR(SQLCODE));
  END;
  SELECT pm25 INTO v_pm25 FROM measurement WHERE measurement_id = v_mid;
  record_result('P4-I2', 'I: after the rejected call the stored value is unchanged', '1000', TO_CHAR(v_pm25));
  BEGIN
    v_pm25 := 20;
    proc_correct_pm25(-1, v_pm25);
    record_result('P4-I3', 'I: unknown reading must be rejected', '-20006', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P4-I3', 'I: unknown reading must be rejected', '-20006', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_pm25 := NULL;
    proc_correct_pm25(v_mid, v_pm25);
    record_result('P4-I4', 'I: NULL value must be rejected', '-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P4-I4', 'I: NULL value must be rejected', '-20001', TO_CHAR(SQLCODE));
  END;

  ---------------------------------------------------------------- proc_delete_trajectory
  DBMS_OUTPUT.PUT_LINE('--- proc_delete_trajectory ---');
  SELECT COUNT(*) INTO v_n FROM measurement WHERE trajectory_id = v_trip;
  record_result('P5-N0', 'N: the test trip holds 4 readings before the delete', '4', TO_CHAR(v_n));
  proc_delete_trajectory(v_trip, v_n);
  record_result('P5-N1', 'N: OUT parameter reports the readings removed with the trip', '4', TO_CHAR(v_n));
  SELECT COUNT(*) INTO v_n FROM measurement WHERE trajectory_id = v_trip;
  record_result('P5-N2', 'N: no reading of the deleted trip is left (cascade)', '0', TO_CHAR(v_n));
  SELECT COUNT(*) INTO v_n FROM trajectory WHERE trajectory_id = v_trip;
  record_result('P5-N3', 'N: the trip itself is gone', '0', TO_CHAR(v_n));
  BEGIN
    proc_delete_trajectory(v_trip, v_n);
    record_result('P5-I1', 'I: deleting the same trip again must be rejected', '-20004', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P5-I1', 'I: deleting the same trip again must be rejected', '-20004', TO_CHAR(SQLCODE));
  END;
  BEGIN
    proc_delete_trajectory(NULL, v_n);
    record_result('P5-I2', 'I: NULL trip must be rejected', '-20004', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('P5-I2', 'I: NULL trip must be rejected', '-20004', TO_CHAR(SQLCODE));
  END;

  ROLLBACK;
  SELECT COUNT(*) INTO v_n FROM device WHERE serial_number = c_serial;
  record_result('P-END', 'After ROLLBACK no test device remains', '0', TO_CHAR(v_n));
  DBMS_OUTPUT.PUT_LINE('SUMMARY: ' || v_pass || ' passed, ' || v_fail || ' failed');
END;
/
