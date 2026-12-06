-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_trace_tx2_batch_refresh.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase VI task 5, TRANSACTION 2: one big transaction = rebuild the trip summary for ALL trips with the bulk
-- process pkg_airpulse_ops.refresh_trip_summary (reads all 505,947 readings, writes 813 summary rows) and COMMIT.
-- IMPORTANT: disconnect and reconnect shema_admin_pdb (or open a new unshared worksheet) BEFORE running this
-- script, so that a NEW trace file is created for this transaction and the two traces are not mixed.
-- After running: copy the trace file name printed below, then run TKPROF (see trace/README.md).

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SHOW CON_NAME

ALTER SESSION SET tracefile_identifier = 'airpulse_tx2';
ALTER SESSION SET timed_statistics = TRUE;
ALTER SESSION SET EVENTS '10046 trace name context forever, level 8';

-- TRANSACTION 2 -------------------------------------------------------------------------------------
DECLARE
  v_rows PLS_INTEGER;
BEGIN
  pkg_airpulse_ops.refresh_trip_summary(v_rows);
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Summary rows written: ' || v_rows);
END;
/

ALTER SESSION SET EVENTS '10046 trace name context off';
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';
