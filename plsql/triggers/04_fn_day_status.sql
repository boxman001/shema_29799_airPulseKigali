-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 04_fn_day_status.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI, task 2: function that says whether a day is a WEEKDAY, a HOLIDAY or a WEEKEND.
--   fn_day_status()              -> status of today (or of the test date, when one is set)
--   fn_day_status(DATE '...')    -> status of that day
-- HOLIDAY wins over the weekday/weekend answer. A holiday only counts when it lies in the "upcoming
-- month" window: from today up to the last day of the NEXT calendar month (see holiday_window_end).
-- That window is computed with ADD_MONTHS and LAST_DAY, so at a month end or year end it simply
-- rolls over (on 2026-12-12 the window ends 2027-01-31). A holiday beyond the window is not yet "upcoming".
-- Weekday test uses TRUNC(date,'IW') (Monday of the ISO week), which does not depend on the language setting.
-- Changes are allowed only when the answer is WEEKEND.

CREATE OR REPLACE FUNCTION fn_day_status (
  p_date IN DATE DEFAULT NULL
) RETURN VARCHAR2 IS
  c_status_weekday CONSTANT VARCHAR2(10) := 'WEEKDAY';
  c_status_weekend CONSTANT VARCHAR2(10) := 'WEEKEND';
  c_status_holiday CONSTANT VARCHAR2(10) := 'HOLIDAY';
  c_first_weekend_offset CONSTANT PLS_INTEGER := 5;     -- Monday = 0 ... Saturday = 5, Sunday = 6
  v_today   DATE := TRUNC(pkg_airpulse_rules.rule_date);
  v_day     DATE := TRUNC(NVL(p_date, pkg_airpulse_rules.rule_date));
  v_name    holidays.holiday_name%TYPE;
BEGIN
  BEGIN
    SELECT holiday_name
    INTO   v_name
    FROM   holidays
    WHERE  holiday_date = v_day
    AND    holiday_date BETWEEN v_today AND pkg_airpulse_rules.holiday_window_end(v_today);
    RETURN c_status_holiday;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN         -- predefined: not a holiday in the window, keep checking
      NULL;
  END;

  IF v_day - TRUNC(v_day, 'IW') < c_first_weekend_offset THEN
    RETURN c_status_weekday;
  END IF;
  RETURN c_status_weekend;
EXCEPTION
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20099, 'fn_day_status: unexpected error: ' || SQLERRM);
END fn_day_status;
/
SHOW ERRORS
