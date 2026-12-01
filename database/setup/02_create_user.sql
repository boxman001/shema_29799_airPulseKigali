-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_create_user.sql
-- Run as     : SYSTEM or SYS, connected to the CDB root; the script switches to the PDB
-- =====================================================================

-- Task 2: admin user for the PDB.
ALTER SESSION SET CONTAINER = c_29799_shema_airpulse_db;
SHOW CON_NAME

-- Lab-only convention: the password is the first name. Never do this on a real system.
CREATE USER shema_admin IDENTIFIED BY shema;
GRANT DBA TO shema_admin;

SELECT username, account_status FROM dba_users WHERE username = 'SHEMA_ADMIN';

-- Next: create a new connection in SQL Developer with
--   user shema_admin / password shema, service name c_29799_shema_airpulse_db,
-- connect with it and take the Task 2 screenshot (SHOW USER and SHOW CON_NAME).
