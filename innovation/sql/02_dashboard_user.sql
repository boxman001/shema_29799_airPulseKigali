-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_dashboard_user.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VII innovation, step 2: the account Power BI connects with.
-- Least privilege: u_dashboard can log in and SELECT the vw_dash_* views, nothing else.
-- It has no access to the base tables, no INSERT/UPDATE/DELETE and no EXECUTE on any procedure, so the
-- dashboard cannot change data and cannot bypass the Phase VI weekday/holiday rule.
-- Replace <your_password> before running (never commit the real password).

SHOW CON_NAME

BEGIN
  FOR r IN (SELECT 'DROP USER u_dashboard CASCADE' AS s FROM dba_users WHERE username = 'U_DASHBOARD') LOOP
    EXECUTE IMMEDIATE r.s;
  END LOOP;
  FOR r IN (SELECT 'DROP ROLE r_airpulse_dashboard' AS s FROM dba_roles WHERE role = 'R_AIRPULSE_DASHBOARD') LOOP
    EXECUTE IMMEDIATE r.s;
  END LOOP;
END;
/

CREATE ROLE r_airpulse_dashboard;
GRANT CREATE SESSION TO r_airpulse_dashboard;
GRANT SELECT ON shema_admin.vw_dash_kpi      TO r_airpulse_dashboard;
GRANT SELECT ON shema_admin.vw_dash_daily    TO r_airpulse_dashboard;
GRANT SELECT ON shema_admin.vw_dash_hourly   TO r_airpulse_dashboard;
GRANT SELECT ON shema_admin.vw_dash_land_use TO r_airpulse_dashboard;
GRANT SELECT ON shema_admin.vw_dash_device   TO r_airpulse_dashboard;
GRANT SELECT ON shema_admin.vw_dash_map      TO r_airpulse_dashboard;
GRANT SELECT ON shema_admin.vw_dash_audit    TO r_airpulse_dashboard;

CREATE USER u_dashboard IDENTIFIED BY "<your_password>" ACCOUNT UNLOCK;
GRANT r_airpulse_dashboard TO u_dashboard;

SELECT grantee, table_name, privilege FROM dba_tab_privs
WHERE  grantee = 'R_AIRPULSE_DASHBOARD' ORDER BY table_name;
