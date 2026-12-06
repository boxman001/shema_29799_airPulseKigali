-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 04_proc_correct_pm25.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V, procedure 4: correct the PM2.5 value of one stored reading.
--   p_measurement_id IN     : the reading to correct
--   p_pm25           IN OUT : the new value going in; the value really stored (rounded to the
--                             column's 2 decimals) coming out
-- The procedure does not COMMIT: the calling program decides.

CREATE OR REPLACE PROCEDURE proc_correct_pm25 (
  p_measurement_id IN     measurement.measurement_id%TYPE,
  p_pm25           IN OUT measurement.pm25%TYPE
) IS
  v_new_pm25 measurement.pm25%TYPE;
BEGIN
  SAVEPOINT sp_correct_pm25;

  IF fn_is_valid_pm25(p_pm25) = 0 THEN
    RAISE pkg_airpulse_const.e_invalid_pm25;
  END IF;

  UPDATE measurement
  SET    pm25 = p_pm25
  WHERE  measurement_id = p_measurement_id
  RETURNING pm25 INTO v_new_pm25;

  IF SQL%ROWCOUNT = 0 THEN
    RAISE pkg_airpulse_const.e_measurement_not_found;
  END IF;

  p_pm25 := v_new_pm25;
EXCEPTION
  WHEN pkg_airpulse_const.e_invalid_pm25 THEN
    ROLLBACK TO SAVEPOINT sp_correct_pm25;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_invalid_pm25,
      'PM2.5 value ' || NVL(TO_CHAR(p_pm25), 'NULL') || ' is not valid. Allowed range: '
      || pkg_airpulse_const.c_pm25_min || ' to ' || pkg_airpulse_const.c_pm25_max || '.');
  WHEN pkg_airpulse_const.e_measurement_not_found THEN
    ROLLBACK TO SAVEPOINT sp_correct_pm25;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_measurement_not_found,
      'Reading ' || NVL(TO_CHAR(p_measurement_id), 'NULL') || ' does not exist.');
  WHEN OTHERS THEN
    ROLLBACK TO SAVEPOINT sp_correct_pm25;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;                                         -- keep clear messages such as -20101 (rule) unchanged
    END IF;
    RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
      'proc_correct_pm25: unexpected error: ' || SQLERRM);
END proc_correct_pm25;
/
SHOW ERRORS
