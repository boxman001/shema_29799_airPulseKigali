# Phase VI – weekday / holiday rule, triggers and audit log

Rule: no INSERT, UPDATE or DELETE on DEVICE, TRAJECTORY or MEASUREMENT on weekdays (Mon-Fri) or on public holidays of the upcoming month. Every attempt, allowed or denied, is written to `AUDIT_LOG`.

Run order (as SHEMA_ADMIN, PDB `c_29799_shema_airpulse_db`):

| # | Script | Object |
|---|---|---|
| 1 | `01_create_holidays_and_audit_log.sql` | tables HOLIDAYS, AUDIT_LOG, sequence |
| 2 | `02_load_holidays.sql` | Rwanda public holidays Dec 2026 - Dec 2027 |
| 3 | `03_pkg_airpulse_rules_spec.sql` | package specification |
| 4 | `04_fn_day_status.sql` | function WEEKDAY / HOLIDAY / WEEKEND |
| 5 | `05_pkg_airpulse_rules_body.sql` | package body (autonomous audit logging, private helpers) |
| 6 | `06_trg_device_rule.sql` | simple trigger on DEVICE |
| 7 | `07_trg_trajectory_rule.sql` | simple trigger on TRAJECTORY |
| 8 | `08_trg_measurement_rule.sql` | compound trigger on MEASUREMENT |
| 9 | `09_vw_upcoming_holidays.sql` | view of the holidays in the upcoming-month window |

Security scripts are in `plsql/security/` (run `01_proc_search_devices.sql`, then `02_roles_and_users.sql`).

Phase V procedures in `plsql/procedures/` were re-created with one change: a clear error message coming from a trigger (for example -20101) is passed to the user unchanged instead of being wrapped as "unexpected error".

Note: once the triggers exist, every change to DEVICE, TRAJECTORY or MEASUREMENT is refused on weekdays, also for SHEMA_ADMIN (loading scripts from Phase IV and the Phase V tests must be run on a weekend or after `EXEC pkg_airpulse_rules.set_test_date(DATE '2026-12-12')`).
