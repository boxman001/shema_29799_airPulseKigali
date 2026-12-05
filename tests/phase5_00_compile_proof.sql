-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase5_00_compile_proof.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V proof that every object compiled without errors (design question 7).
-- Expected: every row below has status VALID, invalid_objects = 0 and USER_ERRORS returns no rows.

SET SERVEROUTPUT ON SIZE UNLIMITED
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_name IN ('PKG_AIRPULSE_CONST', 'PKG_AIRPULSE_OPS',
                       'FN_IS_VALID_PM25', 'FN_IS_VALID_COORDINATES', 'FN_AQI_CATEGORY',
                       'FN_GET_DEVICE_ID', 'FN_TRIP_AVG_PM25',
                       'PROC_REGISTER_DEVICE', 'PROC_START_TRAJECTORY', 'PROC_ADD_MEASUREMENT',
                       'PROC_CORRECT_PM25', 'PROC_DELETE_TRAJECTORY')
ORDER BY object_type, object_name;

SELECT COUNT(*) AS invalid_objects
FROM   user_objects
WHERE  object_type IN ('PACKAGE', 'PACKAGE BODY', 'FUNCTION', 'PROCEDURE')
AND    status <> 'VALID';

-- Compilation errors of any stored object: must return no rows.
SELECT name, type, line, position, text
FROM   user_errors
ORDER BY name, type, sequence;
