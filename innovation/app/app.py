# =====================================================================
# Name       : Shema Christian
# Student ID : 29799
# Group      : C
# Project    : AirPulse Kigali (airpulse)
# Script     : app.py
# Run as     : u_dashboard (read-only), PDB c_29799_shema_airpulse_db
# =====================================================================
# Phase VII innovation: live analytics dashboard (Streamlit + python-oracledb).
# The app only READS the seven vw_dash_* views with the read-only account u_dashboard.
# It cannot change data, so it cannot bypass the Phase VI weekday/holiday rule.
# The password is never stored in this file: set the environment variable AIRPULSE_DASH_PW
# (or type it in the sidebar).

import os
import oracledb
import pandas as pd
import streamlit as st

DSN = os.environ.get("AIRPULSE_DSN", "localhost:1521/c_29799_shema_airpulse_db")
USER = os.environ.get("AIRPULSE_DASH_USER", "u_dashboard")

st.set_page_config(page_title="AirPulse Kigali", layout="wide")
st.title("AirPulse Kigali - air quality dashboard")
st.caption("Live data from Oracle 21c, PDB C_29799_SHEMA_AIRPULSE_DB, read-only account U_DASHBOARD")

password = os.environ.get("AIRPULSE_DASH_PW") or st.sidebar.text_input("Password of u_dashboard", type="password")
if not password:
    st.info("Enter the password of u_dashboard in the sidebar to connect.")
    st.stop()


@st.cache_data(ttl=300, show_spinner="Reading from Oracle ...")
def load(view: str) -> pd.DataFrame:
    # view names come from the fixed list below, never from user input
    with oracledb.connect(user=USER, password=password, dsn=DSN) as conn:
        with conn.cursor() as cur:
            cur.execute(f"SELECT * FROM shema_admin.{view}")
            cols = [c[0].lower() for c in cur.description]
            return pd.DataFrame(cur.fetchall(), columns=cols)


try:
    kpi = load("vw_dash_kpi").iloc[0]
    daily = load("vw_dash_daily")
    hourly = load("vw_dash_hourly")
    land = load("vw_dash_land_use")
    device = load("vw_dash_device")
    tiles = load("vw_dash_map")
    audit = load("vw_dash_audit")
except oracledb.Error as e:
    st.error(f"Could not read from Oracle: {e}")
    st.stop()

with oracledb.connect(user=USER, password=password, dsn=DSN) as c:
    st.sidebar.success("Connected as " + c.username + " to " + DSN)
if st.sidebar.button("Refresh data"):
    st.cache_data.clear()
    st.rerun()

# KPIs ---------------------------------------------------------------
k1, k2, k3, k4, k5 = st.columns(5)
k1.metric("Readings", f"{int(kpi.total_readings):,}")
k2.metric("Devices", int(kpi.devices))
k3.metric("Trips", int(kpi.trips))
k4.metric("Average PM2.5 (ug/m3)", f"{float(kpi.avg_pm25):.2f}")
k5.metric("Readings above 35.4", f"{float(kpi.pct_readings_unhealthy):.1f} %")

# Trend and hour of day ------------------------------------------------
left, right = st.columns(2)
with left:
    st.subheader("Average PM2.5 per day")
    d = daily.copy()
    d["reading_day"] = pd.to_datetime(d["reading_day"])
    st.line_chart(d.set_index("reading_day")["avg_pm25"])
    sel = st.multiselect("Weekday filter", sorted(daily["weekday"].unique()), default=[])
    if sel:
        st.dataframe(daily[daily["weekday"].isin(sel)][["reading_day", "weekday", "readings", "avg_pm25", "aqi_category"]],
                     hide_index=True)
with right:
    st.subheader("Average PM2.5 by hour of day")
    st.bar_chart(hourly.set_index("hour_of_day")["avg_pm25"])

# Land use and devices -------------------------------------------------
left, right = st.columns(2)
with left:
    st.subheader("Land use (ranked by average PM2.5)")
    lu = land.sort_values("pollution_rank")
    st.bar_chart(lu.set_index("land_use")["avg_pm25"])
    st.dataframe(lu, hide_index=True)
with right:
    st.subheader("Devices (ranked by average PM2.5)")
    st.dataframe(device.sort_values("pollution_rank"), hide_index=True)

# Map ------------------------------------------------------------------
st.subheader("Map: average PM2.5 per map tile")
m = tiles.dropna(subset=["latitude", "longitude"]).copy()
m["size"] = (m["avg_pm25"].astype(float) / m["avg_pm25"].astype(float).max()) * 120 + 10
st.map(m, latitude="latitude", longitude="longitude", size="size")

# Security monitoring ----------------------------------------------------
st.subheader("Security monitoring: attempts recorded by the audit log")
if audit.empty:
    st.write("No attempts recorded.")
else:
    a = audit.groupby(["username", "result"], as_index=False)["attempts"].sum()
    st.dataframe(a, hide_index=True)
    st.bar_chart(a.pivot(index="username", columns="result", values="attempts").fillna(0))
st.caption("Rules stay in PL/SQL: this app only reads. A change attempt would be refused by the account (ORA-01031) "
           "and, through the procedures, by the weekday/holiday triggers.")
