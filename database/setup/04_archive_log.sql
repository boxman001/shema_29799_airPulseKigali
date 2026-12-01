-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 04_archive_log.sql
-- Run as     : SYS AS SYSDBA in SQL*Plus on your OWN local installation (needs SHUTDOWN/STARTUP)
-- =====================================================================

-- Check and show the current archive log mode (safe to run anywhere, read-only).
SELECT name, log_mode FROM v$database;

-- Why archive logging cannot be enabled for a single PDB:
-- All PDBs in a container database share one instance, one set of redo log
-- files and one control file. Archiving copies those shared redo logs, and
-- the ARCHIVELOG flag is stored in the CDB's control file, so it applies
-- to the whole CDB. Changing it needs SYSDBA and a restart of the whole CDB.

-- ---------------------------------------------------------------------
-- LOCAL INSTALLATION ONLY. Do NOT run the steps below on the shared lab server.
-- Run them in SQL*Plus (sqlplus / as sysdba), because SQL Developer cannot
-- reliably run SHUTDOWN and STARTUP.
-- ---------------------------------------------------------------------
SHUTDOWN IMMEDIATE
STARTUP MOUNT
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;
ALTER PLUGGABLE DATABASE ALL OPEN;

ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;
