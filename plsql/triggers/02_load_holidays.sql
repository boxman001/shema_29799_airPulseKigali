-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_load_holidays.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI: load the public holidays of Rwanda for the dates used in this project (Dec 2026 - Dec 2027).
-- MERGE makes the script safe to run twice. Only fixed-date holidays and Easter are listed; holidays whose
-- date is announced each year (Eid al-Fitr, Eid al-Adha) are NOT included and must be added by an
-- administrator when announced: INSERT INTO holidays VALUES (DATE 'YYYY-MM-DD', 'name');
-- Verify the list against the official Rwandan holiday calendar before real use.

MERGE INTO holidays h
USING (
  SELECT DATE '2026-12-25' AS holiday_date, 'Christmas Day'                AS holiday_name FROM dual UNION ALL
  SELECT DATE '2026-12-26', 'Boxing Day'                                   FROM dual UNION ALL
  SELECT DATE '2027-01-01', 'New Year''s Day'                              FROM dual UNION ALL
  SELECT DATE '2027-01-02', 'Day after New Year''s Day'                    FROM dual UNION ALL
  SELECT DATE '2027-02-01', 'National Heroes Day'                          FROM dual UNION ALL
  SELECT DATE '2027-03-26', 'Good Friday'                                  FROM dual UNION ALL
  SELECT DATE '2027-03-29', 'Easter Monday'                                FROM dual UNION ALL
  SELECT DATE '2027-04-07', 'Genocide against the Tutsi Memorial Day'      FROM dual UNION ALL
  SELECT DATE '2027-05-01', 'Labour Day'                                   FROM dual UNION ALL
  SELECT DATE '2027-07-01', 'Independence Day'                             FROM dual UNION ALL
  SELECT DATE '2027-07-04', 'Liberation Day'                               FROM dual UNION ALL
  SELECT DATE '2027-08-06', 'Umuganura (Harvest Day)'                      FROM dual UNION ALL
  SELECT DATE '2027-08-15', 'Assumption Day'                               FROM dual UNION ALL
  SELECT DATE '2027-12-25', 'Christmas Day'                                FROM dual UNION ALL
  SELECT DATE '2027-12-26', 'Boxing Day'                                   FROM dual
) s
ON (h.holiday_date = s.holiday_date)
WHEN NOT MATCHED THEN INSERT (holiday_date, holiday_name) VALUES (s.holiday_date, s.holiday_name);

COMMIT;

SELECT TO_CHAR(holiday_date, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS holiday_date, holiday_name
FROM   holidays
ORDER BY holiday_date;
