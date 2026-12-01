-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 03_tablespaces.sql
-- Run as     : SYSTEM or SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

ALTER SESSION SET CONTAINER = c_29799_shema_airpulse_db;
SHOW CON_NAME

-- Task 3: data tablespace
CREATE TABLESPACE airpulse_data
  DATAFILE 'C:\USERS\USER\DOWNLOADS\ORADATA\ORCL\C_29799_SHEMA_AIRPULSE_DB\AIRPULSE_DATA01.DBF'
  SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

-- Index tablespace
CREATE TABLESPACE airpulse_idx
  DATAFILE 'C:\USERS\USER\DOWNLOADS\ORADATA\ORCL\C_29799_SHEMA_AIRPULSE_DB\AIRPULSE_IDX01.DBF'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Temporary tablespace
CREATE TEMPORARY TABLESPACE airpulse_temp
  TEMPFILE 'C:\USERS\USER\DOWNLOADS\ORADATA\ORCL\C_29799_SHEMA_AIRPULSE_DB\AIRPULSE_TEMP01.DBF'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Defaults and quotas for the admin user
ALTER USER shema_admin DEFAULT TABLESPACE airpulse_data;
ALTER USER shema_admin TEMPORARY TABLESPACE airpulse_temp;
ALTER USER shema_admin QUOTA UNLIMITED ON airpulse_data;
ALTER USER shema_admin QUOTA UNLIMITED ON airpulse_idx;
