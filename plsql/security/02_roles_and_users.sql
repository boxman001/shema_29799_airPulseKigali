-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_roles_and_users.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI, task 6: access control (run AFTER 01_proc_search_devices.sql) (who can do what).
-- Principle of least privilege:
--   * SHEMA_ADMIN owns every object and is the only account that can change the data directly, test the rule
--     (set_test_date) or read the audit log of other users.
--   * Application users never get INSERT/UPDATE/DELETE on the tables. They get EXECUTE on the Phase V procedures,
--     which run with the owner's rights, so the triggers still apply and log the real user name.
--   * EXECUTE on pkg_airpulse_rules is granted to nobody: no operator can set a test date to get around the rule.
--   * Everything is granted to roles, never straight to users.
-- Test accounts (passwords are for this exam project only):
--   u_viewer   : read-only        (role r_airpulse_viewer)
--   u_operator : runs the procedures (role r_airpulse_operator)
--   u_auditor  : reads the audit log and holidays only (role r_airpulse_auditor)
--   u_nopriv   : can log in, has no privileges at all

-- Re-runnable: drop old users and roles first (error "does not exist" is ignored) ------------------
BEGIN
  FOR r IN (SELECT 'DROP USER ' || u || ' CASCADE' AS stmt
            FROM (SELECT 'u_viewer' u FROM dual UNION ALL SELECT 'u_operator' FROM dual
                  UNION ALL SELECT 'u_auditor' FROM dual UNION ALL SELECT 'u_nopriv' FROM dual)
            WHERE EXISTS (SELECT 1 FROM dba_users WHERE username = UPPER(u))) LOOP
    EXECUTE IMMEDIATE r.stmt;
  END LOOP;
  FOR r IN (SELECT 'DROP ROLE ' || role AS stmt FROM dba_roles
            WHERE role IN ('R_AIRPULSE_VIEWER', 'R_AIRPULSE_OPERATOR', 'R_AIRPULSE_AUDITOR')) LOOP
    EXECUTE IMMEDIATE r.stmt;
  END LOOP;
END;
/

-- Roles ---------------------------------------------------------------------------------------------
CREATE ROLE r_airpulse_viewer;
CREATE ROLE r_airpulse_operator;
CREATE ROLE r_airpulse_auditor;

GRANT CREATE SESSION TO r_airpulse_viewer;
GRANT CREATE SESSION TO r_airpulse_operator;
GRANT CREATE SESSION TO r_airpulse_auditor;

-- Viewer: read the data, not the audit log
GRANT SELECT ON shema_admin.device             TO r_airpulse_viewer;
GRANT SELECT ON shema_admin.trajectory         TO r_airpulse_viewer;
GRANT SELECT ON shema_admin.location           TO r_airpulse_viewer;
GRANT SELECT ON shema_admin.land_use_type      TO r_airpulse_viewer;
GRANT SELECT ON shema_admin.location_land_use  TO r_airpulse_viewer;
GRANT SELECT ON shema_admin.measurement        TO r_airpulse_viewer;
GRANT SELECT ON shema_admin.trajectory_summary TO r_airpulse_viewer;
GRANT SELECT ON shema_admin.holidays           TO r_airpulse_viewer;
GRANT SELECT ON shema_admin.vw_upcoming_holidays TO r_airpulse_viewer;

-- Operator: everything a viewer can read, plus the Phase V procedures and functions (no direct DML)
GRANT r_airpulse_viewer TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.proc_register_device    TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.proc_start_trajectory   TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.proc_add_measurement    TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.proc_correct_pm25       TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.proc_delete_trajectory  TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.fn_aqi_category         TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.fn_trip_avg_pm25        TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.fn_day_status           TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.pkg_airpulse_ops        TO r_airpulse_operator;
GRANT EXECUTE ON shema_admin.proc_search_devices     TO r_airpulse_operator;

-- Auditor: reads the audit log and the holiday list only
GRANT SELECT ON shema_admin.audit_log TO r_airpulse_auditor;
GRANT SELECT ON shema_admin.holidays  TO r_airpulse_auditor;

-- Users --------------------------------------------------------------------------------------------
CREATE USER u_viewer   IDENTIFIED BY "Viewer2026x"   ACCOUNT UNLOCK;
CREATE USER u_operator IDENTIFIED BY "Operator2026x" ACCOUNT UNLOCK;
CREATE USER u_auditor  IDENTIFIED BY "Auditor2026x"  ACCOUNT UNLOCK;
CREATE USER u_nopriv   IDENTIFIED BY "Nopriv2026x"   ACCOUNT UNLOCK;

GRANT r_airpulse_viewer   TO u_viewer;
GRANT r_airpulse_operator TO u_operator;
GRANT r_airpulse_auditor  TO u_auditor;
GRANT CREATE SESSION      TO u_nopriv;

-- Overview of who holds what -----------------------------------------------------------------------
SELECT grantee, granted_role FROM dba_role_privs
WHERE  grantee IN ('U_VIEWER', 'U_OPERATOR', 'U_AUDITOR', 'U_NOPRIV', 'R_AIRPULSE_OPERATOR')
ORDER BY grantee, granted_role;

SELECT grantee, table_name, privilege FROM dba_tab_privs
WHERE  grantee LIKE 'R_AIRPULSE%' AND owner = 'SHEMA_ADMIN'
ORDER BY grantee, privilege, table_name;
