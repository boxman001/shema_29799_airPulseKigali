-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 05_pkg_airpulse_rules_body.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI: package pkg_airpulse_rules, BODY.
-- Private (hidden) subprograms: build_message, date_source_text.
-- log_attempt uses PRAGMA AUTONOMOUS_TRANSACTION: it commits its own tiny transaction, so a DENIED row
-- stays saved even when the statement that caused it is cancelled and the caller rolls back.

CREATE OR REPLACE PACKAGE BODY pkg_airpulse_rules AS

  c_sysdate_source  CONSTANT VARCHAR2(9) := 'SYSTEM';
  c_test_source     CONSTANT VARCHAR2(9) := 'TEST DATE';
  c_status_weekday  CONSTANT VARCHAR2(10) := 'WEEKDAY';
  c_status_holiday  CONSTANT VARCHAR2(10) := 'HOLIDAY';
  c_result_allowed  CONSTANT VARCHAR2(7) := 'ALLOWED';
  c_result_denied   CONSTANT VARCHAR2(7) := 'DENIED';

  g_test_date DATE := NULL;            -- session-level, NULL = use the system clock

  ------------------------------------------------------------------
  -- PRIVATE: text for the audit column date_source
  ------------------------------------------------------------------
  FUNCTION date_source_text RETURN VARCHAR2 IS
  BEGIN
    RETURN CASE WHEN g_test_date IS NULL THEN c_sysdate_source ELSE c_test_source END;
  END date_source_text;

  ------------------------------------------------------------------
  -- PRIVATE: the clear message shown to the user when a change is denied
  ------------------------------------------------------------------
  FUNCTION build_message (
    p_table_name IN VARCHAR2,
    p_operation  IN VARCHAR2,
    p_day_status IN VARCHAR2
  ) RETURN VARCHAR2 IS
    v_day  DATE := TRUNC(rule_date);
    v_name holidays.holiday_name%TYPE;
    v_why  VARCHAR2(200);
  BEGIN
    IF p_day_status = c_status_holiday THEN
      BEGIN
        SELECT holiday_name INTO v_name FROM holidays WHERE holiday_date = v_day;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN v_name := 'public holiday';
      END;
      v_why := 'a public holiday (' || v_name || ', ' || TO_CHAR(v_day, 'YYYY-MM-DD') || ')';
    ELSE
      v_why := 'a weekday (' || TRIM(TO_CHAR(v_day, 'Day', 'NLS_DATE_LANGUAGE=ENGLISH'))
               || ' ' || TO_CHAR(v_day, 'YYYY-MM-DD') || ')';
    END IF;
    RETURN 'Change denied: ' || p_operation || ' on ' || p_table_name || ' is not allowed on ' || v_why
           || '. Data can only be changed on weekends that are not public holidays.';
  END build_message;

  ------------------------------------------------------------------
  FUNCTION rule_date RETURN DATE IS
  BEGIN
    RETURN NVL(g_test_date, SYSDATE);
  END rule_date;

  FUNCTION holiday_window_end (p_date IN DATE DEFAULT NULL) RETURN DATE IS
  BEGIN
    RETURN LAST_DAY(ADD_MONTHS(TRUNC(NVL(p_date, rule_date)), 1));
  END holiday_window_end;

  PROCEDURE set_test_date (p_date IN DATE) IS
  BEGIN
    IF p_date IS NULL THEN
      RAISE_APPLICATION_ERROR(c_err_test_date, 'The test date cannot be NULL. Use clear_test_date to go back to today.');
    END IF;
    g_test_date := TRUNC(p_date);
  END set_test_date;

  PROCEDURE clear_test_date IS
  BEGIN
    g_test_date := NULL;
  END clear_test_date;

  ------------------------------------------------------------------
  -- Audit row, written and committed in its own autonomous transaction.
  -- If the audit row cannot be written, the change is refused (no unaudited changes).
  ------------------------------------------------------------------
  PROCEDURE log_attempt (
    p_table_name    IN audit_log.table_name%TYPE,
    p_operation     IN audit_log.operation%TYPE,
    p_result        IN audit_log.result%TYPE,
    p_day_status    IN audit_log.day_status%TYPE,
    p_rows_affected IN audit_log.rows_affected%TYPE DEFAULT NULL,
    p_message       IN audit_log.message%TYPE       DEFAULT NULL
  ) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    -- Private functions cannot be called inside a SQL statement, so the values are read into variables first.
    v_username  audit_log.username%TYPE    := SYS_CONTEXT('USERENV', 'SESSION_USER');
    v_rule_date audit_log.rule_date%TYPE   := TRUNC(rule_date);
    v_source    audit_log.date_source%TYPE := date_source_text;
    v_message   audit_log.message%TYPE     := SUBSTR(p_message, 1, 400);
  BEGIN
    INSERT INTO audit_log (username, table_name, operation, result, rule_date, date_source,
                           day_status, rows_affected, message)
    VALUES (v_username, p_table_name, p_operation, p_result,
            v_rule_date, v_source, p_day_status, p_rows_affected, v_message);
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(c_err_audit,
        'The attempt could not be recorded in the audit log, so the change was refused: ' || SQLERRM);
  END log_attempt;

  ------------------------------------------------------------------
  PROCEDURE check_rule (
    p_table_name IN  audit_log.table_name%TYPE,
    p_operation  IN  audit_log.operation%TYPE,
    p_day_status OUT audit_log.day_status%TYPE
  ) IS
    v_message VARCHAR2(400);
  BEGIN
    p_day_status := fn_day_status;
    IF p_day_status IN (c_status_weekday, c_status_holiday) THEN
      RAISE e_change_denied;                         -- user-defined exception
    END IF;
  EXCEPTION
    WHEN e_change_denied THEN
      v_message := build_message(p_table_name, p_operation, p_day_status);
      log_attempt(p_table_name, p_operation, c_result_denied, p_day_status, NULL, v_message);
      RAISE_APPLICATION_ERROR(c_err_denied, v_message);
  END check_rule;

  PROCEDURE enforce (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE
  ) IS
    v_status audit_log.day_status%TYPE;
  BEGIN
    check_rule(p_table_name, p_operation, v_status);
    log_attempt(p_table_name, p_operation, c_result_allowed, v_status, NULL, 'Allowed: weekend, not a holiday.');
  END enforce;

END pkg_airpulse_rules;
/
SHOW ERRORS
