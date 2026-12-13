-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 03_dashboard_tests.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VII innovation, step 3: prove the dashboard account is safe.
-- Replace <your_password> with the password you used in 02_dashboard_user.sql.
-- Expected: the SELECT on a view works; everything else is refused.
-- Run with F5 in the shema_admin_pdb worksheet. The script ends back as SHEMA_ADMIN.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON

PROMPT === 1. u_dashboard connects and reads a dashboard view. Expected: works
CONNECT u_dashboard/"<your_password>"@//localhost:1521/c_29799_shema_airpulse_db
SELECT USER AS connected_as, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb FROM dual;
SELECT total_readings, devices, trips, avg_pm25 FROM shema_admin.vw_dash_kpi;

PROMPT === 2. u_dashboard cannot read the base tables. Expected: ORA-00942
SELECT COUNT(*) FROM shema_admin.measurement;
SELECT COUNT(*) FROM shema_admin.audit_log;

PROMPT === 3. u_dashboard cannot change data (the dashboard cannot bypass the Phase VI rule). Expected: ORA-01031 / ORA-00942
INSERT INTO shema_admin.device (serial_number) VALUES ('SPS30_SN:HACK_DASHBOARD');
DELETE FROM shema_admin.vw_dash_daily;
DELETE FROM shema_admin.measurement;

PROMPT === 4. u_dashboard cannot run procedures. Expected: PLS-00201
DECLARE
  v_id NUMBER;
BEGIN
  shema_admin.proc_register_device('SPS30_SN:HACK_DASHBOARD', v_id);
END;
/

PROMPT === Back to SHEMA_ADMIN
CONNECT shema_admin/shema@//localhost:1521/c_29799_shema_airpulse_db
SELECT USER AS connected_as, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb FROM dual;
SELECT COUNT(*) AS hack_rows_left FROM device WHERE serial_number LIKE '%HACK_DASHBOARD%';
