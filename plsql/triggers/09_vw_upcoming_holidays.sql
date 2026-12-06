-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 09_vw_upcoming_holidays.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI: view of the holidays that are "upcoming" under the rule: from today (or the test date) up to the
-- last day of the next calendar month. Used to show how the window moves at a month end and a year end.

CREATE OR REPLACE VIEW vw_upcoming_holidays AS
SELECT holiday_date,
       holiday_name,
       TO_CHAR(holiday_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_of_week
FROM   holidays
WHERE  holiday_date BETWEEN TRUNC(pkg_airpulse_rules.rule_date)
                        AND pkg_airpulse_rules.holiday_window_end
WITH READ ONLY CONSTRAINT ro_vw_upcoming_holidays;

SELECT * FROM vw_upcoming_holidays ORDER BY holiday_date;
