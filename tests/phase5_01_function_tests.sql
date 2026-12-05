-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase5_01_function_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V tests 1: the 5 functions. Every test prints: id, PASS/FAIL, description, expected, actual.
-- Normal = N, edge case on a business boundary = E, invalid input that must be rejected = I.
-- The script changes no permanent data (it ends with ROLLBACK).

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_text VARCHAR2(200);
  v_num  NUMBER;
  v_id   device.device_id%TYPE;
  v_trip trajectory.trajectory_id%TYPE;

  PROCEDURE record_result (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
    v_ok BOOLEAN := (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL);
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 7) || CASE WHEN v_ok THEN 'PASS  ' ELSE 'FAIL  ' END
      || p_desc || ' | expected: ' || NVL(p_expected, 'NULL') || ' | actual: ' || NVL(p_actual, 'NULL'));
  END record_result;
BEGIN
  DBMS_OUTPUT.PUT_LINE('--- fn_is_valid_pm25 ---');
  record_result('F1-N1', 'N: 25.5 is valid',               '1', TO_CHAR(fn_is_valid_pm25(25.5)));
  record_result('F1-E1', 'E: 0 (lower limit) is valid',    '1', TO_CHAR(fn_is_valid_pm25(0)));
  record_result('F1-E2', 'E: 1000 (upper limit) is valid', '1', TO_CHAR(fn_is_valid_pm25(1000)));
  record_result('F1-E3', 'E: 1000.01 is just above limit', '0', TO_CHAR(fn_is_valid_pm25(1000.01)));
  record_result('F1-E4', 'E: -0.01 is just below limit',   '0', TO_CHAR(fn_is_valid_pm25(-0.01)));
  record_result('F1-I1', 'I: NULL is invalid',             '0', TO_CHAR(fn_is_valid_pm25(NULL)));

  DBMS_OUTPUT.PUT_LINE('--- fn_is_valid_coordinates ---');
  record_result('F2-N1', 'N: Kigali centre (-1.9441, 30.0619)', '1', TO_CHAR(fn_is_valid_coordinates(-1.9441, 30.0619)));
  record_result('F2-E1', 'E: corner of the box (min lat, min lon)', '1',
    TO_CHAR(fn_is_valid_coordinates(pkg_airpulse_const.c_min_lat, pkg_airpulse_const.c_min_lon)));
  record_result('F2-E2', 'E: latitude just above the box', '0',
    TO_CHAR(fn_is_valid_coordinates(pkg_airpulse_const.c_max_lat + 0.0001, 30.0619)));
  record_result('F2-I1', 'I: longitude 200 is impossible',  '0', TO_CHAR(fn_is_valid_coordinates(-1.9, 200)));
  record_result('F2-I2', 'I: NULL latitude',                '0', TO_CHAR(fn_is_valid_coordinates(NULL, 30.0)));
  SELECT COUNT(*) INTO v_num FROM location
  WHERE  fn_is_valid_coordinates(latitude, longitude) = 0;
  record_result('F2-N2', 'N: all 495,571 stored positions are inside the box (rows outside)', '0', TO_CHAR(v_num));

  DBMS_OUTPUT.PUT_LINE('--- fn_aqi_category ---');
  record_result('F3-N1', 'N: 5 is Good',                        'Good',     fn_aqi_category(5));
  record_result('F3-E1', 'E: 9.0 is the top of Good',           'Good',     fn_aqi_category(9.0));
  record_result('F3-E2', 'E: 9.01 is the start of Moderate',    'Moderate', fn_aqi_category(9.01));
  record_result('F3-E3', 'E: 35.4 is the top of Moderate',      'Moderate', fn_aqi_category(35.4));
  record_result('F3-E4', 'E: 35.5 starts Unhealthy for Sensitive', 'Unhealthy for Sensitive', fn_aqi_category(35.5));
  record_result('F3-E5', 'E: 55.5 starts Unhealthy',            'Unhealthy',      fn_aqi_category(55.5));
  record_result('F3-E6', 'E: 125.5 starts Very Unhealthy',      'Very Unhealthy', fn_aqi_category(125.5));
  record_result('F3-E7', 'E: 225.5 starts Hazardous',           'Hazardous',      fn_aqi_category(225.5));
  record_result('F3-E8', 'E: 1000 (upper limit) is Hazardous',  'Hazardous',      fn_aqi_category(1000));
  BEGIN
    v_text := fn_aqi_category(1000.01);
    record_result('F3-I1', 'I: 1000.01 must be rejected', '-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('F3-I1', 'I: 1000.01 must be rejected', '-20001', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_text := fn_aqi_category(NULL);
    record_result('F3-I2', 'I: NULL must be rejected', '-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('F3-I2', 'I: NULL must be rejected', '-20001', TO_CHAR(SQLCODE));
  END;

  DBMS_OUTPUT.PUT_LINE('--- fn_get_device_id ---');
  SELECT MIN(device_id) INTO v_id FROM device;
  SELECT fn_get_device_id(serial_number) INTO v_num FROM device WHERE device_id = v_id;
  record_result('F4-N1', 'N: serial of device ' || v_id || ' returns its id', TO_CHAR(v_id), TO_CHAR(v_num));
  SELECT fn_get_device_id('  ' || serial_number || '  ') INTO v_num FROM device WHERE device_id = v_id;
  record_result('F4-E1', 'E: serial with spaces around it still found', TO_CHAR(v_id), TO_CHAR(v_num));
  BEGIN
    v_num := fn_get_device_id('SPS30_SN:DOES_NOT_EXIST');
    record_result('F4-I1', 'I: unknown serial must be rejected', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('F4-I1', 'I: unknown serial must be rejected', '-20003', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_num := fn_get_device_id(NULL);
    record_result('F4-I2', 'I: NULL serial must be rejected', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('F4-I2', 'I: NULL serial must be rejected', '-20003', TO_CHAR(SQLCODE));
  END;

  DBMS_OUTPUT.PUT_LINE('--- fn_trip_avg_pm25 ---');
  SELECT MIN(trajectory_id) INTO v_trip FROM measurement;
  SELECT ROUND(AVG(pm25), 2) INTO v_num FROM measurement WHERE trajectory_id = v_trip;
  record_result('F5-N1', 'N: average of trip ' || v_trip || ' equals AVG computed directly',
    TO_CHAR(v_num), TO_CHAR(fn_trip_avg_pm25(v_trip)));
  -- Edge: a trip that exists but has no readings returns NULL (temporary rows, rolled back below).
  INSERT INTO device (serial_number) VALUES ('SPS30_SN:TEST_FN_EMPTY') RETURNING device_id INTO v_id;
  INSERT INTO trajectory (device_id, trajectory_no) VALUES (v_id, 1) RETURNING trajectory_id INTO v_trip;
  record_result('F5-E1', 'E: trip without readings returns NULL', NULL, TO_CHAR(fn_trip_avg_pm25(v_trip)));
  BEGIN
    v_num := fn_trip_avg_pm25(-1);
    record_result('F5-I1', 'I: unknown trip must be rejected', '-20004', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('F5-I1', 'I: unknown trip must be rejected', '-20004', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_num := fn_trip_avg_pm25(NULL);
    record_result('F5-I2', 'I: NULL trip must be rejected', '-20004', 'no error');
  EXCEPTION WHEN OTHERS THEN
    record_result('F5-I2', 'I: NULL trip must be rejected', '-20004', TO_CHAR(SQLCODE));
  END;

  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('SUMMARY: ' || v_pass || ' passed, ' || v_fail || ' failed');
END;
/
