-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 09_cascade_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 4: demonstrate each delete rule. Every demo is rolled back at the end,
-- so your data is unchanged. Run after 03_indexes.sql and 07_load_tables.sql.
SET SERVEROUTPUT ON
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

-- DEMO 1: ON DELETE CASCADE (fk_measurement_trajectory): deleting a trip deletes its readings.
DECLARE v_t NUMBER; v_before NUMBER; v_after NUMBER; v_back NUMBER;
BEGIN
  SELECT MIN(trajectory_id) INTO v_t FROM trajectory;
  SELECT COUNT(*) INTO v_before FROM measurement WHERE trajectory_id = v_t;
  DELETE FROM trajectory WHERE trajectory_id = v_t;
  SELECT COUNT(*) INTO v_after FROM measurement WHERE trajectory_id = v_t;
  ROLLBACK;
  SELECT COUNT(*) INTO v_back FROM measurement WHERE trajectory_id = v_t;
  DBMS_OUTPUT.PUT_LINE('DEMO 1 - CASCADE: trip ' || v_t || ' had ' || v_before || ' readings; after deleting the trip: '
                       || v_after || ' readings; after ROLLBACK: ' || v_back);
END;
/

-- DEMO 2: ON DELETE SET NULL (fk_measurement_location) and ON DELETE CASCADE (fk_location_land_use_location):
-- deleting a position keeps its readings (location_id becomes NULL) and deletes its land-use links.
DECLARE
  v_loc NUMBER; v_m_before NUMBER; v_m_after NUMBER; v_null_before NUMBER; v_null_after NUMBER;
  v_l_before NUMBER; v_l_after NUMBER; v_m_back NUMBER;
BEGIN
  SELECT MIN(location_id) INTO v_loc FROM location_land_use;
  SELECT COUNT(*) INTO v_m_before    FROM measurement WHERE location_id = v_loc;
  SELECT COUNT(*) INTO v_null_before FROM measurement WHERE location_id IS NULL;
  SELECT COUNT(*) INTO v_l_before    FROM location_land_use WHERE location_id = v_loc;
  DELETE FROM location WHERE location_id = v_loc;
  SELECT COUNT(*) INTO v_m_after    FROM measurement WHERE location_id = v_loc;
  SELECT COUNT(*) INTO v_null_after FROM measurement WHERE location_id IS NULL;
  SELECT COUNT(*) INTO v_l_after    FROM location_land_use WHERE location_id = v_loc;
  ROLLBACK;
  SELECT COUNT(*) INTO v_m_back FROM measurement WHERE location_id = v_loc;
  DBMS_OUTPUT.PUT_LINE('DEMO 2 - SET NULL: position ' || v_loc || ' had ' || v_m_before || ' readings; readings with NULL location '
                       || 'went from ' || v_null_before || ' to ' || v_null_after || ' (readings still pointing to the position: ' || v_m_after || ')');
  DBMS_OUTPUT.PUT_LINE('DEMO 2 - CASCADE: land-use links of that position went from ' || v_l_before || ' to ' || v_l_after);
  DBMS_OUTPUT.PUT_LINE('After ROLLBACK the position again has ' || v_m_back || ' readings');
END;
/

-- DEMO 3: NO ACTION (fk_trajectory_device): a device that still has trips cannot be deleted.
BEGIN
  DELETE FROM device WHERE device_id = (SELECT MIN(device_id) FROM device);
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: delete accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('DEMO 3 - NO ACTION (device with trips): ' || SQLERRM);
  ROLLBACK;
END;
/

-- DEMO 4: NO ACTION (fk_location_land_use_type): a land-use type in use cannot be deleted.
BEGIN
  DELETE FROM land_use_type WHERE name = 'major_road';
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: delete accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('DEMO 4 - NO ACTION (land-use type in use): ' || SQLERRM);
  ROLLBACK;
END;
/

-- DEMO 5: key updates. Oracle has no ON UPDATE CASCADE, so changing a parent key that
-- children use is rejected.
BEGIN
  UPDATE device SET device_id = 9999 WHERE device_id = (SELECT MIN(device_id) FROM device);
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: update accepted');
  ROLLBACK;
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('DEMO 5 - UPDATE of a parent key: ' || SQLERRM);
  ROLLBACK;
END;
/

-- How key updates are handled in Oracle (no ON UPDATE CASCADE):
-- 1. All primary keys here are surrogate keys fed by sequences and are never changed, so no key update is needed.
-- 2. If a key really had to change, within one transaction: insert the new parent row, update the
--    children to point to it, then delete the old parent row.
-- 3. Alternatively, make the foreign key DEFERRABLE INITIALLY DEFERRED, so it is checked at COMMIT.
-- 4. Natural values such as the device serial number live in a UNIQUE column, so they can be updated freely.
