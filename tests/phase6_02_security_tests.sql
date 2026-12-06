-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase6_02_security_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI tests 2: access control. Each step connects as a different user and tries something.
-- Expected errors are the evidence (they appear as red "Error report" lines); read the line under each heading.
-- Run this script with F5 in the shema_admin_pdb worksheet. It uses CONNECT, so it ends back as SHEMA_ADMIN.
-- Service name = PDB name. Passwords are the ones created in plsql/security/02_roles_and_users.sql.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON

PROMPT === 1. u_nopriv (can log in, no privileges). Expected: ORA-00942 table or view does not exist
CONNECT u_nopriv/"Nopriv2026x"@//localhost:1521/c_29799_shema_airpulse_db
SELECT USER AS connected_as, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb FROM dual;
SELECT COUNT(*) FROM shema_admin.device;
INSERT INTO shema_admin.device (serial_number) VALUES ('SPS30_SN:HACK_NOPRIV');

PROMPT === 2. u_viewer (read-only). SELECT works; INSERT, DELETE and reading AUDIT_LOG are blocked. Expected: ORA-01031 and ORA-00942
CONNECT u_viewer/"Viewer2026x"@//localhost:1521/c_29799_shema_airpulse_db
SELECT USER AS connected_as, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb FROM dual;
SELECT COUNT(*) AS devices_visible FROM shema_admin.device;
INSERT INTO shema_admin.device (serial_number) VALUES ('SPS30_SN:HACK_VIEWER');
DELETE FROM shema_admin.measurement WHERE measurement_id = 1;
SELECT COUNT(*) FROM shema_admin.audit_log;
DECLARE
  v_id NUMBER;
BEGIN
  shema_admin.proc_register_device('SPS30_SN:HACK_VIEWER', v_id);   -- no EXECUTE privilege
END;
/

PROMPT === 3. u_operator (runs procedures, no direct DML, cannot use the test date). Expected: ORA-01031, then PLS-00201 / ORA-06550
CONNECT u_operator/"Operator2026x"@//localhost:1521/c_29799_shema_airpulse_db
SELECT USER AS connected_as, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb FROM dual;
INSERT INTO shema_admin.device (serial_number) VALUES ('SPS30_SN:HACK_OPERATOR');
BEGIN
  shema_admin.pkg_airpulse_rules.set_test_date(DATE '2026-12-12');   -- trying to cheat the weekday rule
END;
/
UPDATE shema_admin.audit_log SET result = 'ALLOWED';                  -- trying to erase denied attempts

PROMPT === 4. u_operator calls the allowed route (a procedure). Today the rule decides: ALLOWED on a weekend, ORA-20101 on a weekday
SET SERVEROUTPUT ON
DECLARE
  v_id shema_admin.device.device_id%TYPE;
BEGIN
  shema_admin.proc_register_device('SPS30_SN:TEST_P6_OPERATOR', v_id);
  DBMS_OUTPUT.PUT_LINE('ALLOWED: device_id = ' || v_id || ' (weekend)');
  ROLLBACK;
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('DENIED : ' || SQLERRM);
END;
/

PROMPT === 5. u_auditor reads the audit log (user names of the attempts above) but cannot change it or the data
CONNECT u_auditor/"Auditor2026x"@//localhost:1521/c_29799_shema_airpulse_db
SELECT USER AS connected_as, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb FROM dual;
SELECT username, TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS') AS attempt_time, table_name, operation, result
FROM   (SELECT * FROM shema_admin.audit_log WHERE username = 'U_OPERATOR' ORDER BY audit_id DESC)
WHERE  ROWNUM <= 5;
DELETE FROM shema_admin.audit_log;
SELECT COUNT(*) FROM shema_admin.device;

PROMPT === Back to SHEMA_ADMIN
CONNECT shema_admin/shema@//localhost:1521/c_29799_shema_airpulse_db
SELECT USER AS connected_as, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb FROM dual;
