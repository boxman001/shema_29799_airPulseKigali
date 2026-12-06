-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : phase6_audit_queries.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI: audit log queries. Each query starts with the business question it answers.

SET LINESIZE 200
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

-- Q1. What happened most recently? (newest 20 attempts, with the user name)
SELECT audit_id, username, TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS') AS attempt_time, table_name, operation,
       result, TO_CHAR(rule_date, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS rule_date, date_source, day_status, rows_affected
FROM   (SELECT * FROM audit_log ORDER BY audit_id DESC)
WHERE  ROWNUM <= 20
ORDER BY audit_id DESC;

-- Q2. Who was denied, how often, and on which tables? (spot accounts that keep trying on forbidden days)
SELECT username, table_name, operation, COUNT(*) AS denied_attempts,
       MIN(TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS')) AS first_attempt,
       MAX(TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS')) AS last_attempt
FROM   audit_log
WHERE  result = 'DENIED'
GROUP BY username, table_name, operation
ORDER BY denied_attempts DESC, username;

-- Q3. Allowed versus denied per user (is the rule respected, who actually changes data?)
SELECT username,
       SUM(CASE WHEN result = 'ALLOWED' THEN 1 ELSE 0 END) AS allowed,
       SUM(CASE WHEN result = 'DENIED'  THEN 1 ELSE 0 END) AS denied,
       COUNT(*)                                            AS total
FROM   audit_log
GROUP BY username
ORDER BY total DESC;

-- Q4. Why were attempts denied? (weekday versus holiday)
SELECT day_status, COUNT(*) AS denied_attempts
FROM   audit_log
WHERE  result = 'DENIED'
GROUP BY day_status
ORDER BY denied_attempts DESC;

-- Q5. Which attempts used a TEST DATE instead of the real clock? (separates tests from real use)
SELECT date_source, result, COUNT(*) AS attempts
FROM   audit_log
GROUP BY date_source, result
ORDER BY date_source, result;

-- Q6. Rows changed by allowed statements on each protected table
SELECT table_name, operation, COUNT(*) AS statements, SUM(rows_affected) AS rows_changed
FROM   audit_log
WHERE  result = 'ALLOWED'
GROUP BY table_name, operation
ORDER BY table_name, operation;
