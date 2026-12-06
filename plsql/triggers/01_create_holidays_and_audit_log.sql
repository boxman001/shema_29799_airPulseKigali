-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_create_holidays_and_audit_log.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI, task 1: the HOLIDAYS table (public holidays that block changes) and the AUDIT_LOG table
-- (one row for every attempt to INSERT, UPDATE or DELETE on a protected table, allowed or denied).
-- Naming follows Phase IV: pk_, ck_<table>_<column>, nn_<table>_<column>, idx_, seq_. No SYS_C names.

-- HOLIDAYS -------------------------------------------------------------------
CREATE TABLE holidays (
  holiday_date DATE          CONSTRAINT nn_holidays_date NOT NULL,
  holiday_name VARCHAR2(100) CONSTRAINT nn_holidays_name NOT NULL
) TABLESPACE airpulse_data;

ALTER TABLE holidays ADD CONSTRAINT pk_holidays PRIMARY KEY (holiday_date) USING INDEX TABLESPACE airpulse_idx;
-- A holiday is a whole day: the time part must be midnight, so comparisons by date are exact.
ALTER TABLE holidays ADD CONSTRAINT ck_holidays_date CHECK (holiday_date = TRUNC(holiday_date));

-- AUDIT_LOG ------------------------------------------------------------------
CREATE SEQUENCE seq_audit_log START WITH 1 INCREMENT BY 1 CACHE 20;

CREATE TABLE audit_log (
  audit_id      NUMBER(12)    DEFAULT seq_audit_log.NEXTVAL CONSTRAINT nn_audit_log_id NOT NULL,
  username      VARCHAR2(128) CONSTRAINT nn_audit_log_username NOT NULL,   -- the user who logged in
  attempt_time  TIMESTAMP     DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_log_time NOT NULL,
  table_name    VARCHAR2(30)  CONSTRAINT nn_audit_log_table NOT NULL,
  operation     VARCHAR2(6)   CONSTRAINT nn_audit_log_operation NOT NULL,
  result        VARCHAR2(7)   CONSTRAINT nn_audit_log_result NOT NULL,
  rule_date     DATE          CONSTRAINT nn_audit_log_rule_date NOT NULL,  -- the day the rule was applied to
  date_source   VARCHAR2(9)   CONSTRAINT nn_audit_log_date_source NOT NULL,-- SYSTEM clock or TEST DATE
  day_status    VARCHAR2(10)  CONSTRAINT nn_audit_log_day_status NOT NULL, -- WEEKDAY, HOLIDAY or WEEKEND
  rows_affected NUMBER(10),                                                -- known for allowed statements
  message       VARCHAR2(400)
) TABLESPACE airpulse_data;

ALTER TABLE audit_log ADD CONSTRAINT pk_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_operation   CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_result      CHECK (result IN ('ALLOWED', 'DENIED'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_date_source CHECK (date_source IN ('SYSTEM', 'TEST DATE'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_day_status  CHECK (day_status IN ('WEEKDAY', 'HOLIDAY', 'WEEKEND'));

CREATE INDEX idx_audit_log_time ON audit_log (attempt_time) TABLESPACE airpulse_idx;

SELECT table_name, tablespace_name FROM user_tables WHERE table_name IN ('HOLIDAYS', 'AUDIT_LOG') ORDER BY table_name;
