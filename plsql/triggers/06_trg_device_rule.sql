-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 06_trg_device_rule.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI, task 3: SIMPLE trigger on DEVICE. Fires once before every INSERT, UPDATE or DELETE statement.
-- It denies the statement (with a clear message) on weekdays and public holidays and writes the audit row
-- for both allowed and denied attempts. All logic is in pkg_airpulse_rules; the trigger only names the table
-- and the operation.

CREATE OR REPLACE TRIGGER trg_device_rule
BEFORE INSERT OR UPDATE OR DELETE ON device
DECLARE
  v_operation audit_log.operation%TYPE;
BEGIN
  v_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_airpulse_rules.enforce('DEVICE', v_operation);
END trg_device_rule;
/
SHOW ERRORS
