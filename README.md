# AirPulse Kigali – air quality database

| | |
|---|---|
| **Project** | AirPulse Kigali (`airpulse`) |
| **Student** | Shema Christian |
| **Student ID** | 29799 |
| **Group** | C |
| **Course** | INSY 8311 – Database Development with PL/SQL (instructor Eric Maniraguha) |
| **PDB name** | `C_29799_SHEMA_AIRPULSE_DB` (Oracle 21c; schema owner `SHEMA_ADMIN`) |
| **GitHub** | https://github.com/boxman001/shema_29799_airPulseKigali |

## 1. Problem and objectives
> Replace this section with your Phase 0 wording if it differs (`docs/proposal/`).

**Problem.** Low-cost sensors on moving vehicles produce hundreds of thousands of PM2.5 readings in Kigali, but raw CSV files cannot tell the city which routes, land uses and hours of the day have the worst air, and nothing protects the data from careless changes.

**Main objective.** Build an Oracle database that stores the mobile PM2.5 measurements in a clean, normalised form, enforces business rules in PL/SQL, audits every change attempt, and shows the results in a live dashboard.

**Specific objectives.**
1. Design the data in 3NF and document it (ERD, data dictionary).
2. Create a dedicated PDB, admin user and tablespaces.
3. Clean and load 505,947 readings into six tables with constraints and indexes.
4. Provide procedures, functions, a package, cursors and window-function analyses.
5. Block changes on weekdays and public holidays with triggers, and record every attempt in an audit log.
6. Apply least-privilege access control and prevent SQL injection.
7. Show the results in a live analytics dashboard connected to the database.

## 2. Data source
| | |
|---|---|
| Dataset | Kigali mobile PM2.5 measurements (`Kigali-Data-Processed.csv`), 1–20 September 2021 |
| Link | `<<paste the download link from data/dataset_card.md>>` |
| Licence | `<<paste the licence from data/dataset_card.md>>` |
| Size | original 337.5 MB, 2,023,786 rows; stored subset 84.4 MB, 505,947 rows (every 4th row, unchanged) |
| Raw file | `data/raw/kigali_pm25_subset.csv` |
| Dataset card | [data/dataset_card.md](data/dataset_card.md) |

## 3. Business process (Phase I)
Tool: `<<tool you used, for example draw.io>>`. Diagram: [docs/business_process/business_process.pdf](docs/business_process/business_process.pdf). Published link: `<<paste your published link if the Phase I brief asked for one>>`.

## 4. Database design (Phase II)
- ERD: ![ERD](docs/design/erd.png)
- Data dictionary: [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
- Normalisation (UNF → 3NF): [docs/design/normalization.md](docs/design/normalization.md)

Main tables: `DEVICE`, `TRAJECTORY`, `LOCATION`, `LAND_USE_TYPE`, `LOCATION_LAND_USE`, `MEASUREMENT` (505,947 rows, 813 trips, 17 devices). Support tables: `TRAJECTORY_SUMMARY`, `HOLIDAYS`, `AUDIT_LOG`.

## 5. How to run (in order)
Run the scripts with SQL Developer (`@full\path\script.sql`, F5). Replace the folder paths in `database/setup/01_create_pdb.sql` and `03_tablespaces.sql` with the folders of your own Oracle installation. Passwords are for this exam project only; use your own in `<your_password>` placeholders.

| Step | Connect as | Scripts |
|---|---|---|
| 1. PDB, user, tablespaces (Phase III) | `sys` as SYSDBA, service `XE` (container) | `database/setup/01_create_pdb.sql`, `02_create_user.sql`, `03_tablespaces.sql`, `05_verify.sql` (`04_archive_log.sql` is optional and needs SQL*Plus) |
| 2. Tables (Phase IV) | `shema_admin`, service `c_29799_shema_airpulse_db` | `database/ddl/01_create_tables.sql`, `02_constraints.sql`, `03_indexes.sql` |
| 3. Load the data | `shema_admin`, then PowerShell | `database/dml/05_staging_load.sql`; then `sqlldr userid=shema_admin/<your_password>@localhost:1521/c_29799_shema_airpulse_db control=database\dml\stg_kigali.ctl log=database\dml\stg_kigali.log`; then `06_clean.sql`, `07_load_tables.sql`, `database/ddl/04_views.sql` |
| 4. Tests of Phase IV | `shema_admin` | `database/tests/08_constraint_tests.sql`, `09_cascade_tests.sql`, `10_validation.sql` |
| 5. PL/SQL (Phase V) | `shema_admin` | `plsql/setup/01_*`, `plsql/packages/01_*`, `plsql/functions/01–05`, `plsql/packages/02_*`, `plsql/procedures/01–05`; analytics `plsql/analytics/01–05` |
| 6. Triggers, audit, security (Phase VI) | `shema_admin` | `plsql/triggers/01–09`, `plsql/security/01`, `02` |
| 7. Tests | `shema_admin` | `tests/phase5_00…04_*.sql`, `tests/phase6_01…03_*.sql` (results in `tests/results/`) |
| 8. Innovation | `shema_admin`, then PowerShell | `innovation/sql/01–03` (see `innovation/README.md`), then `streamlit run innovation/app/app.py` |

Expected counts after step 3: DEVICE 17, TRAJECTORY 813, LOCATION 495,571, MEASUREMENT 505,947.

## 6. PL/SQL, triggers and security (Phases V and VI)
- **Package `pkg_airpulse_const`**: constants and user-defined exceptions (PM2.5 limits, air-quality bands, error codes).
- **Functions**: `fn_is_valid_pm25`, `fn_is_valid_coordinates`, `fn_aqi_category`, `fn_get_device_id`, `fn_trip_avg_pm25`, `fn_day_status`.
- **Procedures**: `proc_register_device`, `proc_start_trajectory`, `proc_add_measurement`, `proc_correct_pm25`, `proc_delete_trajectory`, `proc_search_devices`.
- **Package `pkg_airpulse_ops`**: `refresh_trip_summary` (explicit cursor, `BULK COLLECT … LIMIT`, `FORALL`) and `trip_report`.
- **Analytics (window functions)**: `RANK`, `LAG`, `LEAD`, running total and moving average, `DENSE_RANK`.
- **Rule:** no INSERT, UPDATE or DELETE on `DEVICE`, `TRAJECTORY` or `MEASUREMENT` on weekdays or on public holidays of the upcoming month. Triggers `trg_device_rule`, `trg_trajectory_rule` and the compound trigger `trg_measurement_rule` call `pkg_airpulse_rules`; the denial is error `ORA-20101` with a clear message.
- **Audit:** every attempt (allowed or denied) is written to `AUDIT_LOG` through an autonomous transaction, so a denied attempt stays recorded after the rollback. Queries: `queries/phase6_audit_queries.sql`.
- **Access control:** roles `r_airpulse_viewer`, `r_airpulse_operator`, `r_airpulse_auditor`, `r_airpulse_dashboard`; operators run procedures only, nobody can use the test-date feature except the owner.
- **SQL injection:** bind variables, `DBMS_ASSERT.SIMPLE_SQL_NAME` and a white list in `proc_search_devices`; attacks succeed on a deliberately unsafe copy and fail on the safe procedure (`tests/phase6_03_sql_injection_tests.sql`).
- **Trace:** two transactions traced with event 10046 and TKPROF (`trace/`).
- **Results:** Phase V 96 tests passed; Phase VI rule tests 29 passed, 0 failed; injection tests 12 passed; security tests as expected. Report: [docs/phase6_report.pdf](docs/phase6_report.pdf).

## 7. Innovation – live analytics dashboard
A Streamlit web app (Python, `python-oracledb`) reads seven read-only views (`vw_dash_*`) with the least-privilege account `u_dashboard`. It shows KPIs, a daily trend, PM2.5 by hour of day, land-use and device rankings, a map and the audit-log monitoring. It cannot change data, so the Phase VI rule cannot be bypassed. Details, screenshots and the instructions to run it: [innovation/](innovation/).

## 8. Data pipeline, challenges and future work
**Pipeline:** ![Data pipeline](docs/pipeline/data_pipeline.png)

Raw CSV (`data/raw`) → quality check and 3NF design → PDB and tablespaces → cleaning and loading (SQL*Loader, staging, typed tables) → PL/SQL business logic → triggers and audit log → dashboard → decisions.

**Challenges and how I solved them.**
- *Dirty raw data:* five columns held one timestamp, dates were decimal numbers and the speed had `-1` markers. I loaded everything as text first, cleaned in SQL, logged every change in `cleaning_log` and then converted into typed tables.
- *Loading 505,947 rows:* the SQL Developer import was too slow; SQL*Loader in direct-path mode fixed it.
- *Rule errors lost inside procedures:* a generic `WHEN OTHERS` handler wrapped the trigger error (`ORA-20101`) into `ORA-20099`. I now let errors from −20000 to −20999 pass through unchanged.
- *Private package function in SQL:* `PLS-00231`; values are read into variables first.
- *Audit of denied attempts:* a rollback would erase the log row, so the logging uses an autonomous transaction.
- *Tools:* the first dashboard tool took too long to set up, so I built the dashboard in Python on the same views. After a disk failure I rebuilt the whole database from the scripts in this repository, which proved that they run in order.

**Future work.** Re-trace and tune the batch trip refresh (aggregate before joining); keep daily air-quality alerts in a table; add the yearly Eid holidays through an administrator procedure; scale the data load to the full 2 million rows.

## 9. Repository structure
```
README.md · data/ · docs/ (research, proposal, business_process, design, pipeline, presentation, phase6_report.pdf)
database/ (setup, ddl, dml, tests) · plsql/ · queries/ · tests/ · trace/ · innovation/ · screenshots/
```

## 10. References (APA)
- Oracle. (2021). *Oracle Database 21c documentation: PL/SQL language reference.* https://docs.oracle.com/en/database/oracle/oracle-database/21/
- U.S. Environmental Protection Agency. (2024). *Technical assistance document for the reporting of daily air quality – the Air Quality Index (AQI).* https://www.airnow.gov/
- World Health Organization. (2021). *WHO global air quality guidelines: Particulate matter (PM2.5 and PM10), ozone, nitrogen dioxide, sulfur dioxide and carbon monoxide.* WHO. https://www.who.int/publications/i/item/9789240034228
- `<<Dataset author(s). (year). Title [Data set]. Publisher. URL – copy from data/dataset_card.md>>`
