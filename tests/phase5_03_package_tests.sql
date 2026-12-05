-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase5_03_package_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V tests 3: package pkg_airpulse_ops (bulk cursor process, report function, hidden subprograms).
-- The script ends with ROLLBACK, so trajectory_summary is left as it was.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

DECLARE
  v_pass   PLS_INTEGER := 0;
  v_fail   PLS_INTEGER := 0;
  v_rows   PLS_INTEGER;
  v_expect PLS_INTEGER;
  v_dev    device.device_id%TYPE;
  v_trip   trajectory.trajectory_id%TYPE;
  v_text   VARCHAR2(500);
  v_avg    NUMBER;
  v_cat    trajectory_summary.aqi_category%TYPE;

  PROCEDURE record_result (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL);
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 7) || CASE WHEN v_ok THEN 'PASS  ' ELSE 'FAIL  ' END
      || p_desc || ' | expected: ' || NVL(p_expected, 'NULL') || ' | actual: ' || NVL(p_actual, 'NULL'));
  END record_result;
BEGIN
  DBMS_OUTPUT.PUT_LINE('--- pkg_airpulse_ops.refresh_trip_summary (explicit cursor, BULK COLLECT, FORALL) ---');
  SELECT COUNT(*) INTO v_expect FROM trajectory;
  pkg_airpulse_ops.refresh_trip_summary(v_rows);
  record_result('K1-N1', 'N: one summary row written per trip (all devices)', TO_CHAR(v_expect), TO_CHAR(v_rows));
  SELECT COUNT(*) INTO v_rows FROM trajectory_summary;
  record_result('K1-N2', 'N: trajectory_summary holds one row per trip', TO_CHAR(v_expect), TO_CHAR(v_rows));
  SELECT SUM(reading_count) INTO v_rows FROM trajectory_summary;
  SELECT COUNT(*) INTO v_expect FROM measurement;
  record_result('K1-N3', 'N: summed reading_count equals the number of readings', TO_CHAR(v_expect), TO_CHAR(v_rows));

  SELECT MIN(device_id) INTO v_dev FROM device;
  SELECT COUNT(*) INTO v_expect FROM trajectory WHERE device_id = v_dev;
  pkg_airpulse_ops.refresh_trip_summary(v_rows, v_dev);
  record_result('K1-E1', 'E: refresh for ONE device writes only that device''s trips', TO_CHAR(v_expect), TO_CHAR(v_rows));
  SELECT COUNT(*) INTO v_rows FROM trajectory_summary;
  SELECT COUNT(*) INTO v_expect FROM trajectory;
  record_result('K1-E2', 'E: other devices'' rows are kept (table still has all trips)', TO_CHAR(v_expect), TO_CHAR(v_rows));

  SELECT MIN(trajectory_id) INTO v_trip FROM measurement;
  SELECT avg_pm25, aqi_category INTO v_avg, v_cat FROM trajectory_summary WHERE trajectory_id = v_trip;
  record_result('K1-N4', 'N: stored category equals fn_aqi_category of the stored average', fn_aqi_category(v_avg), v_cat);

  BEGIN
    pkg_airpulse_ops.refresh_trip_summary(v_rows, -1);
    record_result('K1-I1', 'I: unknown device must be rejected', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('K1-I1', 'I: unknown device must be rejected', '-20003', TO_CHAR(SQLCODE));
  END;
  SELECT COUNT(*) INTO v_rows FROM trajectory_summary;
  record_result('K1-I2', 'I: the rejected call left the summary table unchanged', TO_CHAR(v_expect), TO_CHAR(v_rows));

  DBMS_OUTPUT.PUT_LINE('--- pkg_airpulse_ops.trip_report ---');
  v_text := pkg_airpulse_ops.trip_report(v_trip);
  record_result('K2-N1', 'N: report of trip ' || v_trip || ' mentions its readings', 'TRUE',
    CASE WHEN v_text LIKE 'Trip ' || v_trip || ' of SPS30_SN:%readings, average%' THEN 'TRUE' ELSE 'FALSE' END);
  DBMS_OUTPUT.PUT_LINE('        report text: ' || v_text);
  BEGIN
    v_text := pkg_airpulse_ops.trip_report(-1);
    record_result('K2-I1', 'I: unknown trip must be rejected', '-20004', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('K2-I1', 'I: unknown trip must be rejected', '-20004', TO_CHAR(SQLCODE));
  END;

  DBMS_OUTPUT.PUT_LINE('--- private subprograms stay hidden ---');
  BEGIN
    EXECUTE IMMEDIATE 'BEGIN pkg_airpulse_ops.assert_trip_exists(1); END;';
    record_result('K3-I1', 'I: private assert_trip_exists cannot be called from outside', '-6550', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('K3-I1', 'I: private assert_trip_exists cannot be called from outside', '-6550', TO_CHAR(SQLCODE));
  END;

  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('SUMMARY: ' || v_pass || ' passed, ' || v_fail || ' failed');
END;
/
