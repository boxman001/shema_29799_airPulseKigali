-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 07_trg_trajectory_rule.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI, task 3: SIMPLE trigger on TRAJECTORY (same rule and same logging as trg_device_rule).

CREATE OR REPLACE TRIGGER trg_trajectory_rule
BEFORE INSERT OR UPDATE OR DELETE ON trajectory
DECLARE
  v_operation audit_log.operation%TYPE;
BEGIN
  v_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_airpulse_rules.enforce('TRAJECTORY', v_operation);
END trg_trajectory_rule;
/
SHOW ERRORS
