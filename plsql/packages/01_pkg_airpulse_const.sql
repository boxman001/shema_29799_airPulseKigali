-- =====================================================================
-- Name       : Shema Christian
-- Student ID : 29799
-- Group      : C
-- Project    : AirPulse Kigali (airpulse)
-- Script     : 01_pkg_airpulse_const.sql
-- Run as     : SHEMA_ADMIN, connected to the PDB c_29799_shema_airpulse_db
-- =====================================================================
-- Phase V: constants and user-defined exceptions shared by every subprogram.
-- Nothing that may change later (limits, AQI bands, error codes, batch size) is written
-- directly in the code of the functions, procedures or package: it lives here, once.
-- Specification only (no body needed). Run this script FIRST.

CREATE OR REPLACE PACKAGE pkg_airpulse_const AS

  -- Business limits (match the Phase IV check constraints) ------------------
  c_pm25_min        CONSTANT measurement.pm25%TYPE        := 0;
  c_pm25_max        CONSTANT measurement.pm25%TYPE        := 1000;
  c_speed_no_value  CONSTANT measurement.speed%TYPE       := -1;   -- raw "no value" marker
  c_min_measured_at CONSTANT DATE                         := DATE '2021-01-01';
  c_ts_format       CONSTANT VARCHAR2(30)                 := 'YYYY-MM-DD HH24:MI:SS';

  -- Bounding box around Kigali (a reading outside it is a GPS error) --------
  c_min_lat         CONSTANT location.latitude%TYPE       := -2.2;
  c_max_lat         CONSTANT location.latitude%TYPE       := -1.7;
  c_min_lon         CONSTANT location.longitude%TYPE      := 29.8;
  c_max_lon         CONSTANT location.longitude%TYPE      := 30.4;

  -- Every device serial starts with this text ---------------------------------
  c_serial_prefix   CONSTANT VARCHAR2(20)                 := 'SPS30_SN:';

  -- AQI bands for PM2.5 in ug/m3: upper limit of each band (US EPA breakpoints, 2024)
  c_aqi_good_max        CONSTANT NUMBER := 9.0;
  c_aqi_moderate_max    CONSTANT NUMBER := 35.4;
  c_aqi_sensitive_max   CONSTANT NUMBER := 55.4;
  c_aqi_unhealthy_max   CONSTANT NUMBER := 125.4;
  c_aqi_very_unhealthy_max CONSTANT NUMBER := 225.4;

  c_cat_good            CONSTANT VARCHAR2(30) := 'Good';
  c_cat_moderate        CONSTANT VARCHAR2(30) := 'Moderate';
  c_cat_sensitive       CONSTANT VARCHAR2(30) := 'Unhealthy for Sensitive';
  c_cat_unhealthy       CONSTANT VARCHAR2(30) := 'Unhealthy';
  c_cat_very_unhealthy  CONSTANT VARCHAR2(30) := 'Very Unhealthy';
  c_cat_hazardous       CONSTANT VARCHAR2(30) := 'Hazardous';

  -- Bulk processing: rows fetched per round trip -----------------------------
  c_batch_size      CONSTANT PLS_INTEGER := 200;

  -- Error numbers (RAISE_APPLICATION_ERROR accepts -20000 .. -20999) --------
  c_err_invalid_pm25        CONSTANT PLS_INTEGER := -20001;
  c_err_invalid_coordinates CONSTANT PLS_INTEGER := -20002;
  c_err_device_not_found    CONSTANT PLS_INTEGER := -20003;
  c_err_trajectory_not_found CONSTANT PLS_INTEGER := -20004;
  c_err_duplicate_measurement CONSTANT PLS_INTEGER := -20005;
  c_err_measurement_not_found CONSTANT PLS_INTEGER := -20006;
  c_err_invalid_input       CONSTANT PLS_INTEGER := -20007;
  c_err_duplicate_trajectory CONSTANT PLS_INTEGER := -20008;
  c_err_unexpected          CONSTANT PLS_INTEGER := -20099;

  -- User-defined exceptions, tied to the numbers above ------------------------
  e_invalid_pm25          EXCEPTION;
  e_invalid_coordinates   EXCEPTION;
  e_device_not_found      EXCEPTION;
  e_trajectory_not_found  EXCEPTION;
  e_duplicate_measurement EXCEPTION;
  e_measurement_not_found EXCEPTION;
  e_invalid_input         EXCEPTION;
  e_duplicate_trajectory  EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_invalid_pm25,          -20001);
  PRAGMA EXCEPTION_INIT(e_invalid_coordinates,   -20002);
  PRAGMA EXCEPTION_INIT(e_device_not_found,      -20003);
  PRAGMA EXCEPTION_INIT(e_trajectory_not_found,  -20004);
  PRAGMA EXCEPTION_INIT(e_duplicate_measurement, -20005);
  PRAGMA EXCEPTION_INIT(e_measurement_not_found, -20006);
  PRAGMA EXCEPTION_INIT(e_invalid_input,         -20007);
  PRAGMA EXCEPTION_INIT(e_duplicate_trajectory,  -20008);

END pkg_airpulse_const;
/
SHOW ERRORS
