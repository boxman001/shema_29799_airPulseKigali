# Innovation: AirPulse Kigali analytics dashboard (Python + Streamlit)

**Author:** Shema Christian, ID 29799, Group C · **PDB:** `C_29799_SHEMA_AIRPULSE_DB` · **Tool:** Python + Streamlit + python-oracledb (versions: run `pip list` and note them here: `<versions>`). The Phase 0 option, an analytics dashboard, is unchanged; Power BI Desktop was tried first but its set-up took too long, so a Streamlit dashboard was built on the same views.

## What it does
A live dashboard on the 505,947 PM2.5 readings in the Oracle database. It shows, for Kigali:
- **KPIs:** total readings, devices, trips, average and maximum PM2.5, % of readings above 35.4 µg/m³ (unhealthy for sensitive groups).
- **Trend:** average PM2.5 per day, with the air-quality category.
- **Hour of day:** which hours are the most polluted.
- **Land use:** which land-use types (roads, markets, residential, ...) have the dirtiest air (`DENSE_RANK`).
- **Devices:** the 17 sensors ranked by average PM2.5 (`RANK`).
- **Map:** average PM2.5 per map tile.
- **Security monitoring:** allowed and denied attempts from the Phase VI audit log.

The tool only **shows** the data. All rules stay in PL/SQL (Phase V/VI): the dashboard account cannot change data, so it cannot bypass the weekday/holiday trigger.

## Files
| File | Purpose |
|---|---|
| `sql/01_dashboard_views.sql` | the 7 read-only views `vw_dash_*` that the dashboard reads |
| `sql/02_dashboard_user.sql` | role `r_airpulse_dashboard` and user `u_dashboard` (SELECT on those views only) |
| `sql/03_dashboard_tests.sql` | proves the dashboard account is read-only |
| `app/app.py`, `app/requirements.txt` | the Streamlit dashboard |
| `screenshots/` | dashboard, connection, security test |

## How to run
1. As `SHEMA_ADMIN` in SQL Developer (PDB `c_29799_shema_airpulse_db`), run `sql/01_dashboard_views.sql`, then `sql/02_dashboard_user.sql` (replace `<your_password>`).
2. Run `sql/03_dashboard_tests.sql` (same password) and save the output.
3. Install Python 3.10 or newer, then in PowerShell from the repo folder:
   ```
   pip install -r innovation\app\requirements.txt
   $env:AIRPULSE_DASH_PW = "<your_password>"
   streamlit run innovation\app\app.py
   ```
   The dashboard opens in the browser at `http://localhost:8501`. No Oracle client is needed (python-oracledb thin mode).
4. Click **Refresh data** in the sidebar to pull new data from the database.

## What the dashboard shows
| Part | Data | Content |
|---|---|---|
| KPI row | `vw_dash_kpi` | readings, devices, trips, average PM2.5, % above 35.4 |
| Line chart | `vw_dash_daily` | average PM2.5 per day, weekday filter |
| Column chart | `vw_dash_hourly` | average PM2.5 by hour of day |
| Bar chart and table | `vw_dash_land_use` | land use ranked by average PM2.5 |
| Table | `vw_dash_device` | devices ranked by average PM2.5 |
| Map | `vw_dash_map` | average PM2.5 per map tile |
| Security monitoring | `vw_dash_audit` | allowed and denied attempts per user |

## Security of the innovation
- `u_dashboard` has `CREATE SESSION` and `SELECT` on seven views only (`02_dashboard_user.sql`).
- It cannot read `MEASUREMENT` or `AUDIT_LOG` directly, cannot INSERT/UPDATE/DELETE and has no EXECUTE on any procedure (`03_dashboard_tests.sql`: ORA-00942, ORA-01031, PLS-00201).
- The views are `WITH READ ONLY` and aggregated, so no raw rows leave the database.
- The password is read from the environment variable `AIRPULSE_DASH_PW` (or typed in the sidebar); the repository contains only the placeholder `<your_password>`.

## Screenshots to take (each must show the PDB name or the connection)
1. `innovation_views.png`: `01_dashboard_views.sql` output with `CON_NAME`.
2. `innovation_security_test.png`: `03_dashboard_tests.sql` output.
3. `innovation_dashboard.png`: the dashboard in the browser (whole page; the sidebar shows the connection).
