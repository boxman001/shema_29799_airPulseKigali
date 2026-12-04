-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 02_constraints.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================

-- Phase IV, Task 3 and 4: PRIMARY KEY, UNIQUE, CHECK and FOREIGN KEY constraints.
-- All are named by convention and created ENABLED and VALIDATED (Oracle's default).
-- Primary key and unique indexes are stored in the index tablespace (airpulse_idx).

-- Primary keys ---------------------------------------------------------
ALTER TABLE device            ADD CONSTRAINT pk_device            PRIMARY KEY (device_id)                    USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE land_use_type     ADD CONSTRAINT pk_land_use_type     PRIMARY KEY (land_use_type_id)             USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE location          ADD CONSTRAINT pk_location          PRIMARY KEY (location_id)                  USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE trajectory        ADD CONSTRAINT pk_trajectory        PRIMARY KEY (trajectory_id)                USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE location_land_use ADD CONSTRAINT pk_location_land_use PRIMARY KEY (location_id, land_use_type_id) USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE measurement       ADD CONSTRAINT pk_measurement       PRIMARY KEY (measurement_id)               USING INDEX TABLESPACE airpulse_idx;

-- Unique constraints ---------------------------------------------------
ALTER TABLE device        ADD CONSTRAINT uq_device_serial_number  UNIQUE (serial_number)               USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE land_use_type ADD CONSTRAINT uq_land_use_type_name    UNIQUE (name)                        USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE location      ADD CONSTRAINT uq_location_lat_lon      UNIQUE (latitude, longitude)         USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE trajectory    ADD CONSTRAINT uq_trajectory_device_no  UNIQUE (device_id, trajectory_no)    USING INDEX TABLESPACE airpulse_idx;
ALTER TABLE measurement   ADD CONSTRAINT uq_measurement_traj_time UNIQUE (trajectory_id, measured_at) USING INDEX TABLESPACE airpulse_idx;

-- Check constraints ----------------------------------------------------
ALTER TABLE land_use_type ADD CONSTRAINT ck_land_use_type_name         CHECK (name IN ('industrial', 'major_road', 'res_road'));
ALTER TABLE location      ADD CONSTRAINT ck_location_latitude          CHECK (latitude  BETWEEN -90  AND 90);
ALTER TABLE location      ADD CONSTRAINT ck_location_longitude         CHECK (longitude BETWEEN -180 AND 180);
ALTER TABLE trajectory    ADD CONSTRAINT ck_trajectory_trajectory_no   CHECK (trajectory_no > 0);
ALTER TABLE measurement   ADD CONSTRAINT ck_measurement_pm25           CHECK (pm25 BETWEEN 0 AND 1000);
ALTER TABLE measurement   ADD CONSTRAINT ck_measurement_speed          CHECK (speed IS NULL OR speed >= 0);
ALTER TABLE measurement   ADD CONSTRAINT ck_measurement_reading_count  CHECK (reading_count >= 1);
ALTER TABLE measurement   ADD CONSTRAINT ck_measurement_time_diff      CHECK (time_diff IS NULL OR time_diff >= 0);
ALTER TABLE measurement   ADD CONSTRAINT ck_measurement_baseline_15    CHECK (baseline_15 >= 0);
ALTER TABLE measurement   ADD CONSTRAINT ck_measurement_baseline_day   CHECK (baseline_day >= 0);
ALTER TABLE measurement   ADD CONSTRAINT ck_measurement_measured_at    CHECK (measured_at >= DATE '2021-01-01');

-- Foreign keys and delete rules (the update rule is NO ACTION: Oracle has no ON UPDATE CASCADE)
-- NO ACTION: a device with trips cannot be deleted, so trip history is protected.
ALTER TABLE trajectory ADD CONSTRAINT fk_trajectory_device
  FOREIGN KEY (device_id) REFERENCES device (device_id);
-- CASCADE: a reading cannot exist without its trip.
ALTER TABLE measurement ADD CONSTRAINT fk_measurement_trajectory
  FOREIGN KEY (trajectory_id) REFERENCES trajectory (trajectory_id) ON DELETE CASCADE;
-- SET NULL: a reading stays on record (its PM2.5 value is still useful) if its position row is removed.
ALTER TABLE measurement ADD CONSTRAINT fk_measurement_location
  FOREIGN KEY (location_id) REFERENCES location (location_id) ON DELETE SET NULL;
-- CASCADE: a land-use link has no meaning without its position.
ALTER TABLE location_land_use ADD CONSTRAINT fk_location_land_use_location
  FOREIGN KEY (location_id) REFERENCES location (location_id) ON DELETE CASCADE;
-- NO ACTION: a land-use type that is still in use cannot be deleted.
ALTER TABLE location_land_use ADD CONSTRAINT fk_location_land_use_type
  FOREIGN KEY (land_use_type_id) REFERENCES land_use_type (land_use_type_id);

-- Status of every constraint (all must be ENABLED and VALIDATED)
COLUMN constraint_name FORMAT A32
COLUMN table_name      FORMAT A20
SELECT constraint_name, constraint_type, table_name, status, validated, delete_rule
FROM   user_constraints
ORDER  BY table_name, constraint_type, constraint_name;
