-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_create_tables.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 3: create the tables, parent tables before child tables,
-- in the Phase III data tablespace (airpulse_data).
-- Primary keys are surrogate keys fed by sequences (DEFAULT seq.NEXTVAL).
-- Every NOT NULL constraint is named (nn_<table>_<column>), so there are no SYS_C names.
-- Primary, foreign, unique and check constraints are added in 02_constraints.sql.

-- Sequences ------------------------------------------------------------
CREATE SEQUENCE seq_device        START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_trajectory    START WITH 1 INCREMENT BY 1 CACHE 100;
CREATE SEQUENCE seq_location      START WITH 1 INCREMENT BY 1 CACHE 1000;
CREATE SEQUENCE seq_land_use_type START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_measurement   START WITH 1 INCREMENT BY 1 CACHE 1000;

-- Parent tables --------------------------------------------------------
CREATE TABLE device (
  device_id     NUMBER(10)   DEFAULT seq_device.NEXTVAL CONSTRAINT nn_device_device_id NOT NULL,
  serial_number VARCHAR2(50) CONSTRAINT nn_device_serial_number NOT NULL
) TABLESPACE airpulse_data;

CREATE TABLE land_use_type (
  land_use_type_id NUMBER(10)   DEFAULT seq_land_use_type.NEXTVAL CONSTRAINT nn_land_use_type_id NOT NULL,
  name             VARCHAR2(30) CONSTRAINT nn_land_use_type_name NOT NULL
) TABLESPACE airpulse_data;

CREATE TABLE location (
  location_id NUMBER(10) DEFAULT seq_location.NEXTVAL CONSTRAINT nn_location_location_id NOT NULL,
  latitude    NUMBER(9,6) CONSTRAINT nn_location_latitude NOT NULL,
  longitude   NUMBER(9,6) CONSTRAINT nn_location_longitude NOT NULL,
  tile_id     NUMBER(10)  CONSTRAINT nn_location_tile_id NOT NULL
) TABLESPACE airpulse_data;

-- Child tables ---------------------------------------------------------
CREATE TABLE trajectory (
  trajectory_id NUMBER(10) DEFAULT seq_trajectory.NEXTVAL CONSTRAINT nn_trajectory_trajectory_id NOT NULL,
  device_id     NUMBER(10) CONSTRAINT nn_trajectory_device_id NOT NULL,
  trajectory_no NUMBER(10) CONSTRAINT nn_trajectory_trajectory_no NOT NULL
) TABLESPACE airpulse_data;

CREATE TABLE location_land_use (
  location_id      NUMBER(10) CONSTRAINT nn_location_land_use_location NOT NULL,
  land_use_type_id NUMBER(10) CONSTRAINT nn_location_land_use_type NOT NULL
) TABLESPACE airpulse_data;

CREATE TABLE measurement (
  measurement_id NUMBER(10)   DEFAULT seq_measurement.NEXTVAL CONSTRAINT nn_measurement_id NOT NULL,
  trajectory_id  NUMBER(10)   CONSTRAINT nn_measurement_trajectory_id NOT NULL,
  location_id    NUMBER(10),                       -- optional: see ON DELETE SET NULL
  measured_at    DATE         CONSTRAINT nn_measurement_measured_at NOT NULL,
  pm25           NUMBER(6,2)  CONSTRAINT nn_measurement_pm25 NOT NULL,
  speed          NUMBER(7,1),                      -- optional: raw -1 means "no value"
  reading_count  NUMBER(3)    DEFAULT 1 CONSTRAINT nn_measurement_reading_count NOT NULL,
  time_diff      NUMBER(12,3),                     -- optional: 3 values missing in the raw data
  baseline_15    NUMBER(10,4) CONSTRAINT nn_measurement_baseline_15 NOT NULL,
  baseline_day   NUMBER(10,4) CONSTRAINT nn_measurement_baseline_day NOT NULL
) TABLESPACE airpulse_data;

SELECT table_name, tablespace_name FROM user_tables ORDER BY table_name;
