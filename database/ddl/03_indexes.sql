-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 03_indexes.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 5. Run this AFTER the data is loaded (scripts 05, 06, 07),
-- because the execution plan comparison needs real rows.
-- All indexes are stored in the index tablespace (airpulse_idx).
-- Primary key and unique constraints already created their own indexes in airpulse_idx.
-- Foreign key columns already covered by an existing index with the FK as first column:
--   trajectory.device_id          -> uq_trajectory_device_no  (device_id, trajectory_no)
--   measurement.trajectory_id     -> uq_measurement_traj_time (trajectory_id, measured_at)
--   location_land_use.location_id -> pk_location_land_use     (location_id, land_use_type_id)

EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'MEASUREMENT');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'LOCATION');

-- Execution plan BEFORE the index: readings of one day, found by a full table scan.
EXPLAIN PLAN SET STATEMENT_ID = 'before' FOR
  SELECT measurement_id, pm25 FROM measurement
  WHERE  measured_at >= DATE '2021-09-05' AND measured_at < DATE '2021-09-06';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before'));

-- Index 1: date range searches and ORDER BY measured_at.
CREATE INDEX idx_measurement_measured_at ON measurement (measured_at) TABLESPACE airpulse_idx;

-- Execution plan AFTER the index
EXPLAIN PLAN SET STATEMENT_ID = 'after' FOR
  SELECT measurement_id, pm25 FROM measurement
  WHERE  measured_at >= DATE '2021-09-05' AND measured_at < DATE '2021-09-06';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after'));

-- Index 2: composite, FK to location plus time (joins to location, ordered by time).
CREATE INDEX idx_measurement_location_time ON measurement (location_id, measured_at) TABLESPACE airpulse_idx;

-- Index 3: function-based, daily totals (GROUP BY TRUNC(measured_at)) and WHERE TRUNC(measured_at) = ...
CREATE INDEX idx_measurement_measured_day ON measurement (TRUNC(measured_at)) TABLESPACE airpulse_idx;

-- Index 4: FK column land_use_type_id (the other half of the junction table's key).
CREATE INDEX idx_location_land_use_type_id ON location_land_use (land_use_type_id) TABLESPACE airpulse_idx;

-- Index 5: tile_id is searched to compare areas of the city.
CREATE INDEX idx_location_tile_id ON location (tile_id) TABLESPACE airpulse_idx;

COLUMN index_name FORMAT A35
COLUMN table_name FORMAT A20
SELECT index_name, table_name, uniqueness, tablespace_name FROM user_indexes ORDER BY table_name, index_name;
