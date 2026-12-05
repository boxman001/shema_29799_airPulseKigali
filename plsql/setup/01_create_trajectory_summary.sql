-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_create_trajectory_summary.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V: helper table filled by the bulk process pkg_airpulse_ops.refresh_trip_summary.
-- One row per trip (trajectory): number of readings, average and maximum PM2.5, AQI category.
-- Naming follows Phase IV: pk_, fk_<child>_<parent>, nn_<table>_<column>. No SYS_C names.

CREATE TABLE trajectory_summary (
  trajectory_id NUMBER(10)   CONSTRAINT nn_trajectory_summary_trajectory NOT NULL,
  device_id     NUMBER(10)   CONSTRAINT nn_trajectory_summary_device NOT NULL,
  reading_count NUMBER(10)   CONSTRAINT nn_trajectory_summary_readings NOT NULL,
  avg_pm25      NUMBER(8,2),
  max_pm25      NUMBER(6,2),
  aqi_category  VARCHAR2(30),
  summarised_at DATE         CONSTRAINT nn_trajectory_summary_at NOT NULL
) TABLESPACE airpulse_data;

ALTER TABLE trajectory_summary ADD CONSTRAINT pk_trajectory_summary
  PRIMARY KEY (trajectory_id) USING INDEX TABLESPACE airpulse_idx;

-- Deleting a trip also deletes its summary row (same rule as its measurements).
ALTER TABLE trajectory_summary ADD CONSTRAINT fk_trajectory_summary_trajectory
  FOREIGN KEY (trajectory_id) REFERENCES trajectory (trajectory_id) ON DELETE CASCADE;

ALTER TABLE trajectory_summary ADD CONSTRAINT fk_trajectory_summary_device
  FOREIGN KEY (device_id) REFERENCES device (device_id);

SELECT table_name, tablespace_name FROM user_tables WHERE table_name = 'TRAJECTORY_SUMMARY';
