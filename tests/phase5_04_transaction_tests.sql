-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase5_04_transaction_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V tests 4: transactions (design question 5, testing question 5).
--   T1 proves a call that fails part-way leaves the data unchanged (SAVEPOINT + ROLLBACK TO).
--   T2 proves a caller's own SAVEPOINT can undo a whole group of calls.
--   T3 proves COMMIT makes a change permanent and ROLLBACK undoes a delete with its cascade.
-- The only permanent change is a test device that is committed and then removed again.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

DECLARE
  c_serial  CONSTANT VARCHAR2(50) := 'SPS30_SN:TEST_TX_0001';
  c_t0      CONSTANT DATE := DATE '2021-09-02' + 9/24;
  v_pass    PLS_INTEGER := 0;
  v_fail    PLS_INTEGER := 0;
  v_dev     device.device_id%TYPE;
  v_trip_no trajectory.trajectory_no%TYPE;
  v_trip    trajectory.trajectory_id%TYPE;
  v_mid     measurement.measurement_id%TYPE;
  v_loc_before  PLS_INTEGER;
  v_loc_after   PLS_INTEGER;
  v_meas_before PLS_INTEGER;
  v_meas_after  PLS_INTEGER;
  v_n       PLS_INTEGER;

  PROCEDURE record_result (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL);
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 7) || CASE WHEN v_ok THEN 'PASS  ' ELSE 'FAIL  ' END
      || p_desc || ' | expected: ' || NVL(p_expected, 'NULL') || ' | actual: ' || NVL(p_actual, 'NULL'));
  END record_result;
BEGIN
  -- Set-up: a device and a trip, committed so the later ROLLBACKs cannot remove them.
  proc_register_device(c_serial, v_dev);
  v_trip_no := NULL;
  proc_start_trajectory(c_serial, v_trip_no, v_trip);
  COMMIT;
  SELECT COUNT(*) INTO v_n FROM device WHERE serial_number = c_serial;
  record_result('T3-N1', 'COMMIT: the test device is permanent (visible after COMMIT)', '1', TO_CHAR(v_n));

  DBMS_OUTPUT.PUT_LINE('--- T1: a call that fails part-way leaves nothing behind ---');
  proc_add_measurement(v_trip, -1.9500, 30.0600, 99999, c_t0, 40, v_mid);   -- succeeds, creates a position
  SELECT COUNT(*) INTO v_loc_before  FROM location;
  SELECT COUNT(*) INTO v_meas_before FROM measurement;
  BEGIN
    -- NEW position (so a LOCATION row is inserted first) but the SAME time as above:
    -- the MEASUREMENT insert then fails with a duplicate, after the location was already inserted.
    proc_add_measurement(v_trip, -1.9511, 30.0611, 99999, c_t0, 41, v_mid);
    record_result('T1-I1', 'the failing call raises -20005', '-20005', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('T1-I1', 'the failing call raises -20005', '-20005', TO_CHAR(SQLCODE));
  END;
  SELECT COUNT(*) INTO v_loc_after  FROM location;
  SELECT COUNT(*) INTO v_meas_after FROM measurement;
  record_result('T1-N1', 'LOCATION rows: the new position was rolled back (count before = after)',
    TO_CHAR(v_loc_before), TO_CHAR(v_loc_after));
  record_result('T1-N2', 'MEASUREMENT rows: unchanged (count before = after)',
    TO_CHAR(v_meas_before), TO_CHAR(v_meas_after));
  SELECT COUNT(*) INTO v_n FROM measurement WHERE trajectory_id = v_trip;
  record_result('T1-N3', 'the first (successful) reading of the same transaction is still there', '1', TO_CHAR(v_n));

  DBMS_OUTPUT.PUT_LINE('--- T2: the caller''s own SAVEPOINT undoes a group of calls ---');
  SAVEPOINT sp_caller_group;
  proc_add_measurement(v_trip, -1.9500, 30.0600, 99999, c_t0 + 5/86400,  42, v_mid);
  proc_add_measurement(v_trip, -1.9500, 30.0600, 99999, c_t0 + 10/86400, 43, v_mid);
  SELECT COUNT(*) INTO v_n FROM measurement WHERE trajectory_id = v_trip;
  record_result('T2-N1', 'inside the group: 3 readings in the trip', '3', TO_CHAR(v_n));
  ROLLBACK TO SAVEPOINT sp_caller_group;
  SELECT COUNT(*) INTO v_n FROM measurement WHERE trajectory_id = v_trip;
  record_result('T2-N2', 'after ROLLBACK TO SAVEPOINT: only the first reading remains', '1', TO_CHAR(v_n));

  DBMS_OUTPUT.PUT_LINE('--- T3: ROLLBACK undoes a delete and its cascade ---');
  proc_add_measurement(v_trip, -1.9500, 30.0600, 99999, c_t0 + 15/86400, 44, v_mid);
  COMMIT;                                                  -- 2 readings are now permanent
  proc_delete_trajectory(v_trip, v_n);
  record_result('T3-N2', 'delete reports 2 readings removed', '2', TO_CHAR(v_n));
  SELECT COUNT(*) INTO v_n FROM measurement WHERE trajectory_id = v_trip;
  record_result('T3-N3', 'before ROLLBACK: the trip has no readings', '0', TO_CHAR(v_n));
  ROLLBACK;
  SELECT COUNT(*) INTO v_n FROM measurement WHERE trajectory_id = v_trip;
  record_result('T3-N4', 'after ROLLBACK: both readings are back', '2', TO_CHAR(v_n));
  SELECT COUNT(*) INTO v_n FROM trajectory WHERE trajectory_id = v_trip;
  record_result('T3-N5', 'after ROLLBACK: the trip is back', '1', TO_CHAR(v_n));

  -- Clean-up: remove everything this script committed (cascade removes readings, then the device).
  proc_delete_trajectory(v_trip, v_n);
  DELETE FROM device WHERE device_id = v_dev;
  DELETE FROM location WHERE tile_id = 99999 AND latitude IN (-1.9500, -1.9511);
  COMMIT;
  SELECT COUNT(*) INTO v_n FROM device WHERE serial_number = c_serial;
  record_result('T-END', 'clean-up committed: the test device is gone again', '0', TO_CHAR(v_n));

  DBMS_OUTPUT.PUT_LINE('SUMMARY: ' || v_pass || ' passed, ' || v_fail || ' failed');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Test script stopped by an error: ' || SQLERRM);
    DBMS_OUTPUT.PUT_LINE('Run the clean-up lines at the bottom of this file by hand if the test device remains.');
END;
/
-- Manual clean-up (only needed if the block above stopped part-way):
-- DELETE FROM device WHERE serial_number = 'SPS30_SN:TEST_TX_0001';  -- delete its trips first if any
-- COMMIT;
