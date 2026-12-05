-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_pkg_airpulse_ops.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V: package pkg_airpulse_ops = everything that reports on whole trips.
--   PUBLIC  refresh_trip_summary : bulk process, explicit cursor + BULK COLLECT ... LIMIT + FORALL
--   PUBLIC  trip_report          : one-line text report of a trip
--   PRIVATE assert_device_exists, assert_trip_exists : checks used by the public subprograms,
--           hidden because other users must not depend on them.
-- Run AFTER pkg_airpulse_const, the 5 functions, the 5 procedures and setup/01 (summary table).

-- Specification (what other users can see) -----------------------------------
CREATE OR REPLACE PACKAGE pkg_airpulse_ops AS

  -- Rebuild trajectory_summary for one device, or for all devices when p_device_id is NULL.
  -- p_rows_written OUT : how many summary rows were written. Does not COMMIT.
  PROCEDURE refresh_trip_summary (
    p_rows_written OUT PLS_INTEGER,
    p_device_id    IN  device.device_id%TYPE DEFAULT NULL
  );

  -- Example result: Trip 5 of SPS30_SN:...: 1234 readings, average 23.4, maximum 80.1 (Moderate)
  FUNCTION trip_report (
    p_trajectory_id IN trajectory.trajectory_id%TYPE
  ) RETURN VARCHAR2;

END pkg_airpulse_ops;
/
SHOW ERRORS

-- Body (the code, including the hidden subprograms) ---------------------------
CREATE OR REPLACE PACKAGE BODY pkg_airpulse_ops AS

  ------------------------------------------------------------------
  -- PRIVATE: raise -20003 when the device does not exist
  ------------------------------------------------------------------
  PROCEDURE assert_device_exists (p_device_id IN device.device_id%TYPE) IS
    v_id device.device_id%TYPE;
  BEGIN
    SELECT device_id INTO v_id FROM device WHERE device_id = p_device_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_device_not_found,
        'Device ' || NVL(TO_CHAR(p_device_id), 'NULL') || ' does not exist.');
  END assert_device_exists;

  ------------------------------------------------------------------
  -- PRIVATE: raise -20004 when the trip does not exist
  ------------------------------------------------------------------
  PROCEDURE assert_trip_exists (p_trajectory_id IN trajectory.trajectory_id%TYPE) IS
    v_id trajectory.trajectory_id%TYPE;
  BEGIN
    SELECT trajectory_id INTO v_id FROM trajectory WHERE trajectory_id = p_trajectory_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_trajectory_not_found,
        'Trip ' || NVL(TO_CHAR(p_trajectory_id), 'NULL') || ' does not exist.');
  END assert_trip_exists;

  ------------------------------------------------------------------
  -- PUBLIC: bulk refresh of trajectory_summary
  -- One round trip per c_batch_size trips instead of one per trip: the cursor is fetched with
  -- BULK COLLECT ... LIMIT and the rows are written with a single FORALL per batch, which
  -- avoids one context switch between PL/SQL and SQL for every row.
  ------------------------------------------------------------------
  PROCEDURE refresh_trip_summary (
    p_rows_written OUT PLS_INTEGER,
    p_device_id    IN  device.device_id%TYPE DEFAULT NULL
  ) IS
    CURSOR cur_trip_stats (cp_device_id device.device_id%TYPE) IS
      SELECT   t.trajectory_id,
               t.device_id,
               COUNT(m.measurement_id) AS reading_count,
               ROUND(AVG(m.pm25), 2)   AS avg_pm25,
               MAX(m.pm25)             AS max_pm25
      FROM     trajectory t
      LEFT JOIN measurement m ON m.trajectory_id = t.trajectory_id
      WHERE    cp_device_id IS NULL OR t.device_id = cp_device_id
      GROUP BY t.trajectory_id, t.device_id
      ORDER BY t.trajectory_id;

    TYPE t_stats   IS TABLE OF cur_trip_stats%ROWTYPE;
    TYPE t_summary IS TABLE OF trajectory_summary%ROWTYPE;
    l_stats   t_stats;
    l_summary t_summary;
  BEGIN
    SAVEPOINT sp_refresh_trip_summary;
    p_rows_written := 0;

    IF p_device_id IS NOT NULL THEN
      assert_device_exists(p_device_id);                  -- private subprogram
    END IF;

    DELETE FROM trajectory_summary
    WHERE  p_device_id IS NULL OR device_id = p_device_id;

    OPEN cur_trip_stats(p_device_id);
    LOOP
      FETCH cur_trip_stats BULK COLLECT INTO l_stats LIMIT pkg_airpulse_const.c_batch_size;
      EXIT WHEN l_stats.COUNT = 0;

      l_summary := t_summary();
      l_summary.EXTEND(l_stats.COUNT);
      FOR i IN 1 .. l_stats.COUNT LOOP
        l_summary(i).trajectory_id := l_stats(i).trajectory_id;
        l_summary(i).device_id     := l_stats(i).device_id;
        l_summary(i).reading_count := l_stats(i).reading_count;
        l_summary(i).avg_pm25      := l_stats(i).avg_pm25;
        l_summary(i).max_pm25      := l_stats(i).max_pm25;
        l_summary(i).aqi_category  := CASE WHEN l_stats(i).avg_pm25 IS NULL THEN NULL
                                           ELSE fn_aqi_category(l_stats(i).avg_pm25) END;
        l_summary(i).summarised_at := SYSDATE;
      END LOOP;

      FORALL i IN 1 .. l_summary.COUNT
        INSERT INTO trajectory_summary VALUES l_summary(i);
      p_rows_written := p_rows_written + SQL%ROWCOUNT;
    END LOOP;
    CLOSE cur_trip_stats;
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_trip_stats%ISOPEN THEN
        CLOSE cur_trip_stats;
      END IF;
      ROLLBACK TO SAVEPOINT sp_refresh_trip_summary;
      p_rows_written := 0;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;                                            -- already a clear message (-20003)
      END IF;
      RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
        'refresh_trip_summary: unexpected error: ' || SQLERRM);
  END refresh_trip_summary;

  ------------------------------------------------------------------
  -- PUBLIC: one-line report of a trip
  ------------------------------------------------------------------
  FUNCTION trip_report (
    p_trajectory_id IN trajectory.trajectory_id%TYPE
  ) RETURN VARCHAR2 IS
    v_serial   device.serial_number%TYPE;
    v_readings PLS_INTEGER;
    v_max      measurement.pm25%TYPE;
    v_avg      NUMBER;
  BEGIN
    assert_trip_exists(p_trajectory_id);                  -- private subprogram

    SELECT d.serial_number, COUNT(m.measurement_id), MAX(m.pm25)
    INTO   v_serial, v_readings, v_max
    FROM   trajectory t
    JOIN   device d ON d.device_id = t.device_id
    LEFT JOIN measurement m ON m.trajectory_id = t.trajectory_id
    WHERE  t.trajectory_id = p_trajectory_id
    GROUP BY d.serial_number;

    IF v_readings = 0 THEN
      RETURN 'Trip ' || p_trajectory_id || ' of ' || v_serial || ': no readings.';
    END IF;

    v_avg := fn_trip_avg_pm25(p_trajectory_id);
    RETURN 'Trip ' || p_trajectory_id || ' of ' || v_serial || ': ' || v_readings
           || ' readings, average ' || v_avg || ', maximum ' || v_max
           || ' (' || fn_aqi_category(v_avg) || ')';
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(pkg_airpulse_const.c_err_unexpected,
        'trip_report: unexpected error: ' || SQLERRM);
  END trip_report;

END pkg_airpulse_ops;
/
SHOW ERRORS
