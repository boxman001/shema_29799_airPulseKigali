-- SQL*Loader control file for the Phase IV staging table (author: Shema Christian, 29799, group C)
OPTIONS (SKIP=1, ERRORS=1000, DIRECT=TRUE)
LOAD DATA
INFILE 'data\raw\kigali_pm25_subset.csv' "str X'0A'"
BADFILE 'database\dml\stg_kigali.bad'
TRUNCATE
INTO TABLE stg_kigali
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  lat, lon, pm25, date_raw, time_raw, device, speed, date_ft, time_ft, datetime_raw,
  count_raw, time_diff, trajectory_id, baseline_15, baseline_day,
  pm25_detrended_15, pm25_detrended_day, pm25_detrended_comb, tile_id,
  industrial, major_road,
  res_road "REPLACE(:res_road, CHR(13), '')"
)
