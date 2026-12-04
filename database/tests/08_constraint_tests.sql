-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 08_constraint_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 3: prove the constraints work. Each test below tries a bad insert or
-- update; Oracle must reject it, and the error message is printed.
-- Run after 07_load_tables.sql. Nothing here changes the data (every test is rolled back).
SET SERVEROUTPUT ON
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

-- TEST 1: PRIMARY KEY (duplicate device_id)
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 1 - PRIMARY KEY: insert a device with an existing device_id = 1');
  INSERT INTO device (device_id, serial_number) VALUES (1, 'TEST_PK');
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: insert accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Rejected as expected: ' || SQLERRM);
  ROLLBACK;
END;
/

-- TEST 2: UNIQUE (duplicate serial number)
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 2 - UNIQUE: insert a device with an existing serial number');
  INSERT INTO device (serial_number) SELECT serial_number FROM device WHERE ROWNUM = 1;
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: insert accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Rejected as expected: ' || SQLERRM);
  ROLLBACK;
END;
/

-- TEST 3: UNIQUE on a combination of columns (same device and same trip number twice)
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 3 - UNIQUE (device_id, trajectory_no): repeat an existing trip');
  INSERT INTO trajectory (device_id, trajectory_no)
  SELECT device_id, trajectory_no FROM trajectory WHERE ROWNUM = 1;
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: insert accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Rejected as expected: ' || SQLERRM);
  ROLLBACK;
END;
/

-- TEST 4: NOT NULL (device without a serial number)
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 4 - NOT NULL: insert a device with a NULL serial number');
  INSERT INTO device (serial_number) VALUES (NULL);
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: insert accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Rejected as expected: ' || SQLERRM);
  ROLLBACK;
END;
/

-- TEST 5: CHECK on insert (negative PM2.5)
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 5 - CHECK: insert a reading with pm25 = -5');
  INSERT INTO measurement (trajectory_id, measured_at, pm25, baseline_15, baseline_day)
  SELECT MIN(trajectory_id), DATE '2031-01-01', -5, 1, 1 FROM trajectory;
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: insert accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Rejected as expected: ' || SQLERRM);
  ROLLBACK;
END;
/

-- TEST 6: CHECK on update (latitude out of range)
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 6 - CHECK: update a latitude to 200');
  UPDATE location SET latitude = 200 WHERE location_id = (SELECT MIN(location_id) FROM location);
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: update accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Rejected as expected: ' || SQLERRM);
  ROLLBACK;
END;
/

-- TEST 7: CHECK on update (negative speed)
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 7 - CHECK: update a speed to -3');
  UPDATE measurement SET speed = -3 WHERE measurement_id = (SELECT MIN(measurement_id) FROM measurement);
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: update accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Rejected as expected: ' || SQLERRM);
  ROLLBACK;
END;
/

-- TEST 8: FOREIGN KEY (trip of a device that does not exist)
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 8 - FOREIGN KEY: insert a trip for device_id = 99999');
  INSERT INTO trajectory (device_id, trajectory_no) VALUES (99999, 1);
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: insert accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Rejected as expected: ' || SQLERRM);
  ROLLBACK;
END;
/

-- TEST 9: DEFAULT (an insert without reading_count is accepted and gets 1)
DECLARE v_count NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('TEST 9 - DEFAULT: insert a reading without reading_count');
  INSERT INTO measurement (trajectory_id, measured_at, pm25, baseline_15, baseline_day)
  SELECT MIN(trajectory_id), DATE '2031-01-01', 10, 1, 1 FROM trajectory;
  SELECT reading_count INTO v_count FROM measurement WHERE measured_at = DATE '2031-01-01';
  DBMS_OUTPUT.PUT_LINE('Accepted as expected. reading_count was filled with the default: ' || v_count);
  ROLLBACK;
END;
/

-- Status of every constraint
-- Table constraints only. Type O is the WITH READ ONLY marker of the view vw_location_land_use,
-- shown separately below; it is not a table constraint.
SELECT constraint_type, status, validated, COUNT(*) AS total
FROM   user_constraints WHERE constraint_type <> 'O'
GROUP  BY constraint_type, status, validated ORDER BY 1;
SELECT constraint_name, constraint_type, table_name AS view_name, status
FROM   user_constraints WHERE constraint_type = 'O';
