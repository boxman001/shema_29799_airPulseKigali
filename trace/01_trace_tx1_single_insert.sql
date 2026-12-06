-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_trace_tx1_single_insert.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI task 5, TRANSACTION 1: one small transaction = store ONE reading (insert into MEASUREMENT with its
-- location, through proc_add_measurement, including the trigger and the audit row) and COMMIT.
-- Steps: (A) set-up, not traced  (B) trace ON  (C) transaction  (D) trace OFF and show the trace file  (E) clean-up.
-- The rule must allow changes, so the script uses the TEST DATE Saturday 2026-12-12 (change it if you prefer).
-- After running: copy the trace file name printed in step D, then run TKPROF (see trace/README.md).

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SHOW CON_NAME

-- (A) set-up: a test device and trip (not traced) ---------------------------------------------------
EXEC pkg_airpulse_rules.set_test_date(DATE '2026-12-12')

DECLARE
  v_dev     device.device_id%TYPE;
  v_trip_no trajectory.trajectory_no%TYPE := NULL;
  v_trip    trajectory.trajectory_id%TYPE;
BEGIN
  proc_register_device('SPS30_SN:TRACE_TX1', v_dev);
  proc_start_trajectory('SPS30_SN:TRACE_TX1', v_trip_no, v_trip);
  COMMIT;
END;
/

-- (B) trace ON (level 8 = SQL + wait events) ---------------------------------------------------------
ALTER SESSION SET tracefile_identifier = 'airpulse_tx1';
ALTER SESSION SET timed_statistics = TRUE;
ALTER SESSION SET EVENTS '10046 trace name context forever, level 8';

-- (C) TRANSACTION 1 ------------------------------------------------------------------------------------
DECLARE
  v_trip trajectory.trajectory_id%TYPE;
  v_mid  measurement.measurement_id%TYPE;
BEGIN
  SELECT t.trajectory_id INTO v_trip
  FROM   trajectory t JOIN device d ON d.device_id = t.device_id
  WHERE  d.serial_number = 'SPS30_SN:TRACE_TX1';

  proc_add_measurement(v_trip, -1.9500, 30.0600, 99999, DATE '2021-09-30' + 8/24, 12.5, v_mid);
  COMMIT;
END;
/

-- (D) trace OFF and where the file is -----------------------------------------------------------------
ALTER SESSION SET EVENTS '10046 trace name context off';
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

-- (E) clean-up (the audit rows stay) --------------------------------------------------------------------
DECLARE
  v_trip trajectory.trajectory_id%TYPE;
  v_n    PLS_INTEGER;
BEGIN
  SELECT t.trajectory_id INTO v_trip
  FROM   trajectory t JOIN device d ON d.device_id = t.device_id
  WHERE  d.serial_number = 'SPS30_SN:TRACE_TX1';
  proc_delete_trajectory(v_trip, v_n);
  DELETE FROM device WHERE serial_number = 'SPS30_SN:TRACE_TX1';
  DELETE FROM location WHERE tile_id = 99999 AND latitude = -1.95 AND longitude = 30.06;
  COMMIT;
END;
/
EXEC pkg_airpulse_rules.clear_test_date
