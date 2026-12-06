-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 08_trg_measurement_rule.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI, task 3: the COMPOUND trigger, on MEASUREMENT (about 500,000 rows, the table that is loaded in bulk).
-- Why compound and not simple triggers: the three jobs need to share information.
--   BEFORE STATEMENT : check the rule ONCE per statement; if denied, log DENIED and stop before any row is touched
--   AFTER EACH ROW   : only count the rows (no table access, so no mutating-table error)
--   AFTER STATEMENT  : write ONE audit row with the number of rows changed
-- With separate simple triggers the row count could only be passed to the statement-level trigger through a
-- package variable that must be reset by hand, and a row-level trigger that logged would write (and commit)
-- one audit row for every one of up to 500,000 rows.

CREATE OR REPLACE TRIGGER trg_measurement_rule
FOR INSERT OR UPDATE OR DELETE ON measurement
COMPOUND TRIGGER

  v_operation audit_log.operation%TYPE;
  v_status    audit_log.day_status%TYPE;
  v_rows      PLS_INTEGER;

  BEFORE STATEMENT IS
  BEGIN
    v_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_rows := 0;
    pkg_airpulse_rules.check_rule('MEASUREMENT', v_operation, v_status);   -- raises -20101 when denied
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    v_rows := v_rows + 1;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    pkg_airpulse_rules.log_attempt('MEASUREMENT', v_operation, 'ALLOWED', v_status, v_rows,
                                   'Allowed: weekend, not a holiday.');
  END AFTER STATEMENT;

END trg_measurement_rule;
/
SHOW ERRORS
