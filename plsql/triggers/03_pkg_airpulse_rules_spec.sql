-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 03_pkg_airpulse_rules_spec.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI: package pkg_airpulse_rules, SPECIFICATION (what the triggers and administrators can call).
--   check_rule     : applies the weekday/holiday rule; logs a DENIED attempt and raises -20101 when forbidden
--   enforce        : check_rule + logs an ALLOWED attempt (used by the simple triggers)
--   log_attempt    : writes one AUDIT_LOG row in an autonomous transaction (survives a rollback)
--   set_test_date / clear_test_date / rule_date : let an administrator test weekend and holiday behaviour
--                    on any day. The test date lives in the session only and nobody else can call these
--                    procedures: EXECUTE on this package is NOT granted to any role (see plsql/security).
--   holiday_window_end : last day of the "upcoming month" window used for holidays
-- The body is created after fn_day_status (run order 03, 04, 05).

CREATE OR REPLACE PACKAGE pkg_airpulse_rules AS

  c_err_denied     CONSTANT PLS_INTEGER := -20101;   -- change denied by the rule
  c_err_audit      CONSTANT PLS_INTEGER := -20102;   -- audit row could not be written
  c_err_test_date  CONSTANT PLS_INTEGER := -20103;   -- bad test date

  e_change_denied  EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_change_denied, -20101);

  -- Day on which the rule is applied: the test date when one is set, otherwise today.
  FUNCTION rule_date RETURN DATE;

  -- Last day of the next calendar month after p_date (default: the rule date). Works across
  -- a year end: for 2026-12-12 it is 2027-01-31.
  FUNCTION holiday_window_end (p_date IN DATE DEFAULT NULL) RETURN DATE;

  PROCEDURE set_test_date (p_date IN DATE);
  PROCEDURE clear_test_date;

  PROCEDURE log_attempt (
    p_table_name    IN audit_log.table_name%TYPE,
    p_operation     IN audit_log.operation%TYPE,
    p_result        IN audit_log.result%TYPE,
    p_day_status    IN audit_log.day_status%TYPE,
    p_rows_affected IN audit_log.rows_affected%TYPE DEFAULT NULL,
    p_message       IN audit_log.message%TYPE       DEFAULT NULL
  );

  -- Raises -20101 (after logging DENIED) when changes are not allowed; otherwise returns the day status.
  PROCEDURE check_rule (
    p_table_name IN  audit_log.table_name%TYPE,
    p_operation  IN  audit_log.operation%TYPE,
    p_day_status OUT audit_log.day_status%TYPE
  );

  PROCEDURE enforce (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE
  );

END pkg_airpulse_rules;
/
SHOW ERRORS
