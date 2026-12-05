# Phase V – PL/SQL Development (AirPulse Kigali)

Name: Shema Christian · Student ID: 29799 · Group: C · Project: AirPulse Kigali (airpulse)
Schema: `SHEMA_ADMIN` · PDB: `c_29799_shema_airpulse_db`

All code works on the Phase IV tables (DEVICE, TRAJECTORY, LOCATION, MEASUREMENT, LAND_USE_TYPE, LOCATION_LAND_USE).
One helper table, `TRAJECTORY_SUMMARY` (one row per trip), is added in `plsql/setup/` for the bulk process.

## Objects and run order

| Order | Script | Object | Kind |
|---|---|---|---|
| 1 | `plsql/setup/01_create_trajectory_summary.sql` | TRAJECTORY_SUMMARY | helper table |
| 2 | `plsql/packages/01_pkg_airpulse_const.sql` | PKG_AIRPULSE_CONST | package spec: constants + user-defined exceptions |
| 3–7 | `plsql/functions/01…05_*.sql` | FN_IS_VALID_PM25, FN_IS_VALID_COORDINATES, FN_AQI_CATEGORY, FN_GET_DEVICE_ID, FN_TRIP_AVG_PM25 | functions |
| 8–12 | `plsql/procedures/01…05_*.sql` | PROC_REGISTER_DEVICE, PROC_START_TRAJECTORY, PROC_ADD_MEASUREMENT, PROC_CORRECT_PM25, PROC_DELETE_TRAJECTORY | procedures |
| 13 | `plsql/packages/02_pkg_airpulse_ops.sql` | PKG_AIRPULSE_OPS (spec + body) | package with bulk cursor, report, 2 private subprograms |
| 14 | `plsql/analytics/01…05_*.sql` | 5 window-function queries | analytics |
| 15 | `tests/phase5_00…04_*.sql` | compile proof and tests | tests |

The order matters: each object only uses objects created before it.

## Design questions

### 1. Which business problem does each procedure and function solve, and why in the database?

| Object | Business problem it solves |
|---|---|
| `proc_register_device` | A new SPS30 sensor joins the network. Registers it once; asking again returns the same id, so two field apps can never create the same sensor twice. |
| `proc_start_trajectory` | A sensor starts a new trip. Finds the device and gives the next trip number for that device (trip numbers restart for every device in our data). |
| `proc_add_measurement` | Stores one reading. It may need a new position (LOCATION) and then the reading (MEASUREMENT); both must succeed together. It also applies the data rules found in Phase II/IV (no-value speed -1 becomes NULL, PM2.5 0–1000, positions inside Kigali). |
| `proc_correct_pm25` | A reading was entered wrongly and must be corrected with the same validation as a new reading. |
| `proc_delete_trajectory` | A faulty trip (e.g. a sensor left running indoors) must be removed completely, with all its readings. |
| `fn_is_valid_pm25`, `fn_is_valid_coordinates` | Validation: one definition of "a valid reading" used by every procedure and by queries. |
| `fn_aqi_category` | Calculation: turns a PM2.5 number into a health category that decision makers understand. |
| `fn_get_device_id` | Lookup: serial number (what the sensor sends) to device_id (what the tables use). |
| `fn_trip_avg_pm25` | Calculation: the average PM2.5 of a trip, used in reports and queries. |
| `pkg_airpulse_ops.refresh_trip_summary` | The 505,947 readings are summarised per trip (813 trips) in one batch process. |
| `pkg_airpulse_ops.trip_report` | One-line, readable report of a trip. |

Why in the database and not in the application: the rules (valid range, valid area, how a reading is stored) are then enforced in one place for every program that touches the data (a mobile app, a data-loading script, an analyst's tool). A reading and its position are written inside the database in one call, which avoids many round trips and half-finished writes. The CHECK constraints of Phase IV remain the last line of defence; the PL/SQL layer gives clear messages before a constraint fails.

### 2. How will the code keep working if a column's data type or size changes?

Every variable, parameter and return value that holds table data is declared with `%TYPE` (for example `p_pm25 IN measurement.pm25%TYPE`, `v_serial device.serial_number%TYPE`) or `%ROWTYPE` (the bulk process uses `trajectory_summary%ROWTYPE` and `cur_trip_stats%ROWTYPE`). If `pm25` becomes `NUMBER(8,3)` or the serial grows to 80 characters, the code adapts when recompiled and no type or length is typed by hand. INSERT statements always name their columns, so adding a column to a table does not break them.

### 3. Which values might change, and how are they kept out of the code?

All of them are constants in the package spec `pkg_airpulse_const`: PM2.5 limits, the no-value speed marker (-1), the first allowed date, the Kigali bounding box, the serial prefix, the AQI band limits and category names, the bulk batch size (200 rows per fetch) and every error number. To change a limit, the constant is edited in one place and the dependent objects recompile. No function or procedure contains a literal limit.

### 4. Which Oracle errors can each subprogram raise, and what does the user see?

All user-visible errors are `RAISE_APPLICATION_ERROR` messages with fixed numbers. Each subprogram raises a user-defined exception (declared in the package, mapped to its number with `PRAGMA EXCEPTION_INIT`) when a business rule is broken, and catches predefined exceptions to translate them.

| Number | Meaning | Raised by | Translated from |
|---|---|---|---|
| -20001 | PM2.5 value invalid | `fn_aqi_category`, `proc_add_measurement`, `proc_correct_pm25` | user-defined `e_invalid_pm25` |
| -20002 | Position outside Kigali | `proc_add_measurement` | user-defined `e_invalid_coordinates` |
| -20003 | Unknown device | `fn_get_device_id`, `proc_start_trajectory`, `refresh_trip_summary` | predefined `NO_DATA_FOUND` |
| -20004 | Unknown trip | `fn_trip_avg_pm25`, `proc_add_measurement`, `proc_delete_trajectory`, `trip_report` | `NO_DATA_FOUND`, user-defined `e_trajectory_not_found` |
| -20005 | Reading already exists at that time | `proc_add_measurement` | predefined `DUP_VAL_ON_INDEX` (unique constraint) |
| -20006 | Unknown reading | `proc_correct_pm25` | user-defined `e_measurement_not_found` |
| -20007 | Invalid input (empty/wrong serial, bad time or speed, trip number ≤ 0) | `proc_register_device`, `proc_start_trajectory`, `proc_add_measurement` | user-defined `e_invalid_input`, predefined `VALUE_ERROR` |
| -20008 | Trip number already used by the device | `proc_start_trajectory` | `DUP_VAL_ON_INDEX` |
| -20099 | Anything unexpected | every subprogram (`WHEN OTHERS`) | the original `SQLERRM` is added to the text |

An error that already has one of our numbers (-20000 to -20999) passes through `WHEN OTHERS` unchanged, so the first clear message is never overwritten.

### 5. Where should each COMMIT happen?

In the program that calls the procedure, never inside it. A single call is often only one step of a bigger unit of work (for example "start a trip, then add its first 100 readings"); if each procedure committed, a failure in step 50 could not undo steps 1–49. The caller knows when the unit is complete. Inside the procedures only `SAVEPOINT` and `ROLLBACK TO SAVEPOINT` are used, so that one failed call undoes just its own work. The tests (`phase5_04`) show COMMIT, ROLLBACK and a caller-side SAVEPOINT.

### 6. What does each window-function result tell us, and what decision follows?

| File | Window function | What it tells us | Decision |
|---|---|---|---|
| `01_rank_devices_by_pm25` | `RANK()` | Which sensors measured the most polluted air on average | Inspect the top-ranked routes first, or check a sensor far above the others for a fault |
| `02_lag_pm25_spikes` | `LAG()` | The largest jumps between consecutive readings in the longest trip | Investigate a local pollution source; exclude jumps that look like sensor faults |
| `03_lead_time_gaps` | `LEAD()` | The longest silences between a reading and the next one | Maintain devices with dropouts; do not trust averages over the gap |
| `04_running_total_and_moving_average` | `SUM() OVER` (running total), `AVG() OVER` with a 3-row frame | Data collected so far per day, and the smoothed daily PM2.5 trend | Check collection progress; tell a real trend from one bad day |
| `05_dense_rank_land_use` | `DENSE_RANK()`, `MIN() OVER ()` | Which land use (industrial, major road, residential road) is most polluted and by how much | Concentrate traffic or emission measures on the worst land use |

The actual results and their explanation are written in `plsql/analytics/results.md` after the queries were run.

### 7. How will we prove everything compiled without errors?

Each script ends with `SHOW ERRORS`. After all objects are created, `tests/phase5_00_compile_proof.sql` lists all 12 objects from `USER_OBJECTS` (package, package body, functions, procedures) with `STATUS = 'VALID'`, counts objects whose status is not VALID (expected 0) and selects from `USER_ERRORS` (expected: no rows). A screenshot of this output is in `screenshots/`.

### 8. Naming convention and why it matters

| Item | Convention | Example |
|---|---|---|
| Procedure | `proc_<verb>_<noun>` | `proc_add_measurement` |
| Function | `fn_<what_it_returns>` | `fn_aqi_category` |
| Package | `pkg_airpulse_<topic>` | `pkg_airpulse_ops` |
| Explicit cursor | `cur_<what_it_reads>` (parameters `cp_`) | `cur_trip_stats` |
| User-defined exception | `e_<problem>` | `e_invalid_pm25` |
| Parameter | `p_<name>` | `p_trajectory_id` |
| Local variable | `v_<name>` | `v_location_id` |
| Constant | `c_<name>` | `c_batch_size` |
| Collection type | `t_<name>` / variable `l_<name>` | `t_stats`, `l_stats` |
| Savepoint | `sp_<procedure>` | `sp_add_measurement` |

A prefix shows what a name is at a glance (a parameter can never be confused with a column of the same name inside a SQL statement), makes code easy to search, and keeps names consistent with the Phase IV tables (`pk_`, `fk_`, `uq_`, `ck_`, `nn_`, `idx_`, `vw_`).

## Cursor and bulk processing

`pkg_airpulse_ops.refresh_trip_summary` must process every trip of the system (813 trips built from 505,947 readings). It uses an explicit cursor `cur_trip_stats`, fetches 200 trips at a time with `BULK COLLECT ... LIMIT`, and writes each batch with one `FORALL INSERT`. Row by row (`FOR rec IN cursor` with an INSERT inside) would switch between the PL/SQL and SQL engines once per row; bulk processing switches once per batch of 200, which is faster when many rows are handled. `LIMIT` keeps memory small instead of loading everything at once.

## Package and private subprograms

`pkg_airpulse_ops` groups what reports on whole trips: `refresh_trip_summary` and `trip_report` are public. `assert_device_exists` and `assert_trip_exists` are private (declared only in the body): they are implementation details that other users must not depend on, and they are used by the public subprograms. `tests/phase5_03_package_tests.sql` shows that calling a private subprogram from outside fails. The standalone procedures and functions remain independent objects because they are called by applications and by SQL on their own.

## Testing

Tests are in `tests/`. Each test prints `id, PASS/FAIL, description, expected value, actual value`, so a reader compares expected and actual on one line. Ids: `N` = normal input, `E` = edge case on a business boundary (0 and 1000 for PM2.5, 9.0/9.01 and other AQI limits, first allowed date, corner of the Kigali box), `I` = invalid input and the Oracle error it raises. Recorded output is in `tests/results/`. Failure part-way through a transaction is proven in `phase5_04_transaction_tests.sql` by counting rows before and after a call that fails after it already inserted a new position.
