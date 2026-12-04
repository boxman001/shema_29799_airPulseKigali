# Data Dictionary: AirPulse Kigali (Phase IV)

Student: Shema Christian, ID 29799, Group C. Database: PDB `c_29799_shema_airpulse_db`, schema `SHEMA_ADMIN`.
The model has six tables. `stg_kigali`, `stg_kigali_clean` and `cleaning_log` are helper tables used only for loading and cleaning (Tasks 7 to 9); they are not part of the model.

## 1. Tables: purpose, 3NF and keys

### DEVICE
- **Purpose:** one low-cost air sensor (SPS30) used to take readings. 17 rows.
- **Normalization:** created to remove a transitive dependency (reading → trip → device → serial). The serial number describes the sensor, not the trip or the reading, so it is stored once here.
- **Keys:** surrogate primary key `device_id` (sequence), because the serial number is a long text value. `serial_number` is UNIQUE so one sensor is never stored twice.

### TRAJECTORY
- **Purpose:** one trip (journey) made by one sensor. 813 rows.
- **Normalization:** created to remove a repeating group: the pair (device, trip number) repeated on every reading of a trip. In the raw data the trip number restarts for each sensor, so a trip is identified by the pair, not by the number alone.
- **Keys:** surrogate primary key `trajectory_id`; UNIQUE (`device_id`, `trajectory_no`) keeps the real identity of a trip.

### LOCATION
- **Purpose:** one GPS position with the grid tile it falls in. 495,571 rows.
- **Normalization:** created to remove a transitive dependency (reading → position → tile and land use). Checked on the real data: every position has exactly one `tile_id` and one set of land-use flags, so those facts belong to the position, not to the reading.
- **Keys:** surrogate primary key `location_id`; UNIQUE (`latitude`, `longitude`) so a position is stored once.

### LAND_USE_TYPE
- **Purpose:** the kinds of land use near a position: industrial, major road, residential road. 3 rows.
- **Normalization:** a lookup table that replaces three flag columns (a repeating group). A new kind of land use becomes a new row, not a new column.
- **Keys:** surrogate primary key; UNIQUE `name`.

### LOCATION_LAND_USE
- **Purpose:** junction table that links positions to land-use types (many-to-many: a position can have several types, a type applies to many positions). 276,462 rows.
- **Normalization:** resolves the many-to-many relationship. It has no other columns, so no dependency is left.
- **Keys:** composite primary key (`location_id`, `land_use_type_id`); the same link cannot be stored twice.

### MEASUREMENT
- **Purpose:** one PM2.5 reading taken by one sensor on one trip at one position and moment. 505,947 rows.
- **Normalization:** 3NF. Every column depends on the key `measurement_id` only. Device, position, tile and land use were moved out; the three `pm25_detrended_*` columns were dropped because they can be computed from `pm25` and the baselines; the five date and time copies in the raw file are stored once as `measured_at`.
- **Keys:** surrogate primary key `measurement_id`; UNIQUE (`trajectory_id`, `measured_at`): a trip cannot have two readings at the same second.

## 2. Column definitions

### DEVICE
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| device_id | NUMBER(10) | No | PK `pk_device` (sequence `seq_device`) | Short numeric identifier used by foreign keys. |
| serial_number | VARCHAR2(50) | No | NOT NULL `nn_device_serial_number`, UNIQUE `uq_device_serial_number` | Manufacturer serial (e.g. `SPS30_SN:32CAA64C1161ED99`); unique so each sensor appears once. |

### TRAJECTORY
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| trajectory_id | NUMBER(10) | No | PK `pk_trajectory` (sequence `seq_trajectory`) | Identifier of the trip. |
| device_id | NUMBER(10) | No | FK `fk_trajectory_device` → DEVICE | The sensor that made the trip; a trip always has one. |
| trajectory_no | NUMBER(10) | No | NOT NULL, CHECK `ck_trajectory_trajectory_no` (> 0), UNIQUE with device_id `uq_trajectory_device_no` | Trip number from the source file; counts from 1, and is unique only per sensor. |

### LOCATION
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| location_id | NUMBER(10) | No | PK `pk_location` (sequence `seq_location`) | Identifier of the position. |
| latitude | NUMBER(9,6) | No | NOT NULL, CHECK `ck_location_latitude` (-90 to 90), UNIQUE with longitude `uq_location_lat_lon` | GPS latitude with 6 decimals, as in the source. Range check blocks impossible coordinates. |
| longitude | NUMBER(9,6) | No | NOT NULL, CHECK `ck_location_longitude` (-180 to 180) | GPS longitude with 6 decimals. |
| tile_id | NUMBER(10) | No | NOT NULL | Grid tile that contains the position; used to compare areas of the city. |

### LAND_USE_TYPE
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| land_use_type_id | NUMBER(10) | No | PK `pk_land_use_type` (sequence `seq_land_use_type`) | Identifier of the land-use type. |
| name | VARCHAR2(30) | No | NOT NULL, UNIQUE `uq_land_use_type_name`, CHECK `ck_land_use_type_name` (industrial, major_road, res_road) | The only three land-use values present in the source; the check blocks misspellings. |

### LOCATION_LAND_USE
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| location_id | NUMBER(10) | No | PK (composite) `pk_location_land_use`, FK `fk_location_land_use_location` → LOCATION | The position that has this land use. |
| land_use_type_id | NUMBER(10) | No | PK (composite), FK `fk_location_land_use_type` → LAND_USE_TYPE | The land-use type present at that position. |

### MEASUREMENT
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| measurement_id | NUMBER(10) | No | PK `pk_measurement` (sequence `seq_measurement`) | Identifier of the reading. |
| trajectory_id | NUMBER(10) | No | FK `fk_measurement_trajectory` → TRAJECTORY, UNIQUE with measured_at `uq_measurement_traj_time` | The trip the reading belongs to; a reading cannot exist without a trip. |
| location_id | NUMBER(10) | Yes | FK `fk_measurement_location` → LOCATION | Where the reading was taken. Optional so a reading can stay on record if its position row is removed. |
| measured_at | DATE | No | NOT NULL, CHECK `ck_measurement_measured_at` (≥ 2021-01-01) | Moment of the reading in UTC, converted from the text `datetime`. The check blocks dates before the project existed. |
| pm25 | NUMBER(6,2) | No | NOT NULL, CHECK `ck_measurement_pm25` (0 to 1000) | PM2.5 concentration in µg/m³, the main measured value. Cannot be negative. |
| speed | NUMBER(7,1) | Yes | CHECK `ck_measurement_speed` (NULL or ≥ 0) | Speed when read. NULL where the source had -1 (no value, 196 rows) or an impossible value above 200 (22 rows). |
| reading_count | NUMBER(3) | No | NOT NULL, DEFAULT 1, CHECK `ck_measurement_reading_count` (≥ 1) | Raw `count` (1 to 13). Default 1 when not supplied. |
| time_diff | NUMBER(12,3) | Yes | CHECK `ck_measurement_time_diff` (NULL or ≥ 0) | Raw `time_diff`; NULL for the 3 rows that had no value. Cannot be negative. |
| baseline_15 | NUMBER(10,4) | No | NOT NULL, CHECK `ck_measurement_baseline_15` (≥ 0) | 15-minute baseline PM2.5 level from the source. |
| baseline_day | NUMBER(10,4) | No | NOT NULL, CHECK `ck_measurement_baseline_day` (≥ 0) | Daily baseline PM2.5 level from the source. |

All NOT NULL constraints are named `nn_<table>_<column>`. All 47 constraints (31 check or not-null, 6 primary key, 5 foreign key, 5 unique) are ENABLED and VALIDATED.

## 3. Referential actions

### Rules Oracle supports
| Rule | Oracle support | What happens to the child rows when the parent changes | When and why to apply it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | The child rows are deleted automatically together with the parent row. | When a child row has no meaning without its parent, such as a reading without its trip. It saves manual clean-up. |
| ON DELETE SET NULL | Supported (FK column must be nullable) | The child rows stay; the foreign key column is set to NULL. | When the child record is still useful if the parent disappears and the link is optional. |
| NO ACTION / RESTRICT | NO ACTION is Oracle's default (no clause written); RESTRICT is not supported | The delete is rejected with ORA-02292 while child rows exist. | When history must never be lost, so a parent can only be deleted after its children are handled on purpose. |
| ON UPDATE CASCADE | Not supported in Oracle | Not available: changing a parent key that children use is rejected. | Not applicable in Oracle; see the workaround below. |

### Foreign-key decision table
| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_trajectory_device | TRAJECTORY | DEVICE | NO ACTION | A sensor with recorded trips must not be deleted by accident; the trip history would be lost. |
| fk_measurement_trajectory | MEASUREMENT | TRAJECTORY | ON DELETE CASCADE | A reading cannot exist without its trip, so deleting a trip removes its readings. |
| fk_measurement_location | MEASUREMENT | LOCATION | ON DELETE SET NULL | The PM2.5 reading stays useful for time analysis even if its position record is removed. |
| fk_location_land_use_location | LOCATION_LAND_USE | LOCATION | ON DELETE CASCADE | A land-use link has no meaning without its position. |
| fk_location_land_use_type | LOCATION_LAND_USE | LAND_USE_TYPE | NO ACTION | A land-use type that is still linked to positions must not be deleted. |

All rules were demonstrated in `database/tests/09_cascade_tests.sql` (screenshots in `screenshots/`): trip 1 with 626 readings was deleted and the readings disappeared; deleting position 3 set its reading's location to NULL and removed its land-use link; deleting a device with trips and a land-use type in use were rejected with ORA-02292. All demos were rolled back.

### Key updates in Oracle (no ON UPDATE CASCADE)
All primary keys are surrogate keys from sequences and are never changed, so a key update is not needed. If a key ever had to change, the safe way is, in one transaction, to insert the new parent row, update the child rows to point to it and delete the old parent row. The other option is to make the foreign key DEFERRABLE so it is checked at COMMIT. Natural values such as the serial number are kept in UNIQUE columns, not keys, so they can be updated freely.

## 4. Indexes (all stored in tablespace `airpulse_idx`)
| Index | Table (columns) | Justification |
|---|---|---|
| pk_* (6) and uq_* (5) | all tables | Created automatically by the primary key and unique constraints. |
| uq_trajectory_device_no | TRAJECTORY (device_id, trajectory_no) | Also indexes the FK `device_id`, so joins and device deletes do not scan the whole table. |
| uq_measurement_traj_time | MEASUREMENT (trajectory_id, measured_at) | Also indexes the FK `trajectory_id`; makes ON DELETE CASCADE of a trip fast. |
| pk_location_land_use | LOCATION_LAND_USE (location_id, land_use_type_id) | Its first column is the FK `location_id`. |
| idx_location_land_use_type_id | LOCATION_LAND_USE (land_use_type_id) | FK column not covered by the primary key's first column. |
| idx_measurement_location_time | MEASUREMENT (location_id, measured_at) | Composite index on the FK `location_id` plus time; serves joins to LOCATION and ordered reads. |
| idx_measurement_measured_at | MEASUREMENT (measured_at) | Date-range searches; the execution plan changed from TABLE ACCESS FULL to an index range scan (screenshots `phase4_plan_before` and `phase4_plan_after`). |
| idx_measurement_measured_day | MEASUREMENT (TRUNC(measured_at)) | Function-based index for daily totals (`GROUP BY TRUNC(measured_at)`). |
| idx_location_tile_id | LOCATION (tile_id) | `tile_id` is used to compare areas of the city. |

## 5. Views
| View | Type | Purpose |
|---|---|---|
| vw_measurement_report | Reporting (joins four tables) | One readable row per reading: sensor, trip, time, position, tile and PM2.5. |
| vw_daily_pm25_summary | Summary (GROUP BY) | Readings count, average, minimum and maximum PM2.5 per day (20 days). |
| vw_location_land_use | Protected: WITH READ ONLY (constraint `ro_vw_location_land_use`) | Positions with their land-use type. READ ONLY because the view only reports; changes go through the base tables. |
