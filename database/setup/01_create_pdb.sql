-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_create_pdb.sql
-- Run as     : SYSTEM or SYS, connected to the CDB root (CDB$ROOT)
-- =====================================================================

SHOW CON_NAME

-- Task 1: create the pluggable database (25 characters, limit is 30).
-- The FILE_NAME_CONVERT source is the PDB seed folder. Check it first with:
--   SELECT name FROM v$datafile WHERE con_id = 2;
-- pdbadmin is only the bootstrap admin Oracle requires; the real admin user
-- (shema_admin) is created in 02_create_user.sql.
CREATE PLUGGABLE DATABASE c_29799_shema_airpulse_db
  ADMIN USER pdbadmin IDENTIFIED BY "Pdb_boot_29799"
  ROLES = (CONNECT)
  FILE_NAME_CONVERT = (
    'C:\USERS\USER\DOWNLOADS\ORADATA\ORCL\PDBSEED\',
    'C:\USERS\USER\DOWNLOADS\ORADATA\ORCL\C_29799_SHEMA_AIRPULSE_DB\');

-- Open the PDB and save its state so it opens automatically after a restart.
ALTER PLUGGABLE DATABASE c_29799_shema_airpulse_db OPEN;
ALTER PLUGGABLE DATABASE c_29799_shema_airpulse_db SAVE STATE;

SELECT name, open_mode FROM v$pdbs;

-- Task 5: EM Express HTTPS port for this PDB (55 + last two digits of ID 29799).
ALTER SESSION SET CONTAINER = c_29799_shema_airpulse_db;
EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5599);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS https_port FROM dual;
-- Then open https://localhost:5599/em and log in as shema_admin.
