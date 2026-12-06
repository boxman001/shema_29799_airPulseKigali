-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 05_proc_delete_trajectory.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, procedure 5: remove a whole trip. Its readings (and its summary row) are removed by
-- the ON DELETE CASCADE rules from Phase IV, so trip and readings go together or not at all.
--   p_trajectory_id        IN  : the trip to delete
--   p_measurements_deleted OUT : how many readings disappeared with it
-- The procedure does not COMMIT: the caller can still ROLLBACK a mistaken delete.

CREATE OR REPLACE PROCEDURE proc_delete_trajectory (
  p_trajectory_id        IN  trajectory.trajectory_id%TYPE,
  p_measurements_deleted OUT PLS_INTEGER
) IS
BEGIN
  SAVEPOINT sp_delete_trajectory;

  SELECT COUNT(*)
  INTO   p_measurements_deleted
  FROM   measurement
  WHERE  trajectory_id = p_trajectory_id;

  DELETE FROM trajectory WHERE trajectory_id = p_trajectory_id;

  IF SQL%ROWCOUNT = 0 THEN
    RAISE pkg_airpulse_const.e_trajectory_not_found;
  END IF;
EXCEPTION
  WHEN pkg_airpulse_const.e_trajectory_not_found THEN
    p_measurements_deleted := 0;
    ROLLBACK TO SAVEPOINT sp_delete_trajectory;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_trajectory_not_found,
      'Trip ' || NVL(TO_CHAR(p_trajectory_id), 'NULL') || ' does not exist.');
  WHEN OTHERS THEN
    p_measurements_deleted := 0;
    ROLLBACK TO SAVEPOINT sp_delete_trajectory;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;                                         -- keep clear messages such as -20101 (rule) unchanged
    END IF;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'proc_delete_trajectory: unexpected error: ' || SQLERRM);
END proc_delete_trajectory;
/
SHOW ERRORS
