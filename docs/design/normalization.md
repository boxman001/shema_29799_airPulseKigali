# Normalization: UNF → 1NF → 2NF → 3NF

Dataset: Kigali mobile PM2.5 readings (505,947 records, 22 columns, 17 devices, 813 trips, 20 days in September 2021).
All sample rows are real rows from `data/raw/kigali_pm25_subset.csv`.

## 0. UNF (raw file, one wide table)

`lat, lon, pm25, Date, Time, device, Speed, Date_ft, Time_ft, datetime, count, time_diff, trajectory_id, baseline_15, baseline_day, pm25_detrended_15, pm25_detrended_day, pm25_detrended_comb, tile_id, industrial, major.road, res.road`

| lat | lon | pm25 | Date | Time | device | datetime | trajectory_id | tile_id | industrial | major.road | res.road |
|---|---|---|---|---|---|---|---|---|---|---|---|
| -1.969323 | 30.087935 | 83.34 | 20210901 | 73415 | SPS30_SN:32CAA64C1161ED99 | 2021-09-01T05:34:15Z | 1 | 35950 | 0 | 0 | 0 |
| -1.969313 | 30.087939 | 82.87 | 20210901 | 73420 | SPS30_SN:32CAA64C1161ED99 | 2021-09-01T05:34:20Z | 1 | 35950 | 0 | 0 | 0 |
| -1.969309 | 30.087907 | 78.53 | 20210901 | 73740 | SPS30_SN:32CAA64C1161ED99 | 2021-09-01T05:37:40Z | 1 | 35950 | 0 | 0 | 0 |
| -1.969295 | 30.087919 | 80.2 | 20210901 | 73756 | SPS30_SN:32CAA64C1161ED99 | 2021-09-01T05:37:56Z | 1 | 35950 | 0 | 0 | 0 |
| -1.969308 | 30.087915 | 79.21 | 20210901 | 73800 | SPS30_SN:32CAA64C1161ED99 | 2021-09-01T05:38:00Z | 1 | 35950 | 0 | 0 | 0 |

Problems: three land-use flag columns repeat the same kind of value (a repeating group); the device serial and the trip number are repeated on every reading of a trip; the same moment is stored 5 times (`Date`, `Time`, `Date_ft`, `Time_ft`, `datetime`).

## 1. First Normal Form (1NF)

**Change:** the repeating group `industrial`, `major.road`, `res.road` is removed from the reading row. Each flag equal to 1 becomes one row in a separate list (reading, land-use type). Every remaining column holds one value.
**Key of a reading:** (`device`, `trajectory_id`, `datetime`), checked: 0 repeats in 505,947 rows. `trajectory_id` alone is not enough because it restarts for each device (813 distinct device + trip pairs).

Readings (same 5 rows, flags removed):

| device | trajectory_id | datetime | lat | lon | pm25 | tile_id |
|---|---|---|---|---|---|---|
| SPS30_SN:32CAA64C1161ED99 | 1 | 2021-09-01T05:34:15Z | -1.969323 | 30.087935 | 83.34 | 35950 |
| SPS30_SN:32CAA64C1161ED99 | 1 | 2021-09-01T05:34:20Z | -1.969313 | 30.087939 | 82.87 | 35950 |
| SPS30_SN:32CAA64C1161ED99 | 1 | 2021-09-01T05:37:40Z | -1.969309 | 30.087907 | 78.53 | 35950 |
| SPS30_SN:32CAA64C1161ED99 | 1 | 2021-09-01T05:37:56Z | -1.969295 | 30.087919 | 80.2 | 35950 |
| SPS30_SN:32CAA64C1161ED99 | 1 | 2021-09-01T05:38:00Z | -1.969308 | 30.087915 | 79.21 | 35950 |

Land-use list (one row per flag equal to 1). The 5 rows above have all flags 0, so none. Real rows with a flag:

| device | trajectory_id | datetime | land-use type |
|---|---|---|---|
| SPS30_SN:32CAA64C1161ED99 | 3 | 2021-09-01T07:37:06Z | major_road |
| SPS30_SN:32CAA64C1161ED99 | 3 | 2021-09-01T07:37:11Z | major_road |
| SPS30_SN:32CAA64C1161ED99 | 3 | 2021-09-01T07:37:20Z | major_road |

## 2. Second Normal Form (2NF)

Key: (`device`, `trajectory_id`, `datetime`).

| Split | Dependency removed (one sentence) |
|---|---|
| `Date`, `Time`, `Date_ft`, `Time_ft` dropped | Partial dependency: they depend only on `datetime` (part of the key) and repeat the same moment. |
| **TRAJECTORY** created from (`device`, `trajectory_id`) | Repeating group of values: the pair (device, trip number) repeats on every reading of a trip, so a trip becomes its own row with its own key. |

TRAJECTORY (real row):

| trajectory_id (new key) | device | trajectory_no (raw `trajectory_id`) |
|---|---|---|
| 1 | SPS30_SN:32CAA64C1161ED99 | 1 |

## 3. Third Normal Form (3NF)

| Split | Transitive dependency removed (one sentence) |
|---|---|
| **DEVICE** from TRAJECTORY | `reading → trip → device → serial`: the serial describes the device, not the trip, so devices get their own table (17 rows). |
| **LOCATION** from the reading | `reading → (lat, lon) → tile_id and land-use flags`: checked on the real data, each of the 495,571 distinct positions has exactly one `tile_id` and one set of flags (0 exceptions), so these facts belong to the position, not the reading. |
| **LAND_USE_TYPE** and **LOCATION_LAND_USE** | A position can have several land-use types and a type applies to many positions (many-to-many), resolved with a junction table instead of 3 flag columns. |
| `pm25_detrended_15`, `pm25_detrended_day`, `pm25_detrended_comb` dropped | They depend on other non-key columns (`pm25` and the baselines): in the real data 82.87 − 82.96 = −0.09. |

**DEVICE** (17 rows in data)

| device_id | serial_number |
|---|---|
| 1 | SPS30_SN:32CAA64C1161ED99 |
| 2 | SPS30_SN:F6FEAD8A526C0870 |

**TRAJECTORY** (813 rows in data)

| trajectory_id | device_id | trajectory_no |
|---|---|---|
| 1 | 1 | 1 |

**LOCATION** (495,571 rows in data; 10,376 fewer than readings because some positions repeat)

| location_id | latitude | longitude | tile_id |
|---|---|---|---|
| 1 | -1.969323 | 30.087935 | 35950 |
| 2 | -1.969313 | 30.087939 | 35950 |
| 3 | -1.969309 | 30.087907 | 35950 |
| 4 | -1.969295 | 30.087919 | 35950 |
| 5 | -1.969308 | 30.087915 | 35950 |

**LAND_USE_TYPE** (3 rows)

| land_use_type_id | name |
|---|---|
| 1 | industrial |
| 2 | major_road |
| 3 | res_road |

**LOCATION_LAND_USE** (junction): one row per position and type with flag = 1. Real example: the positions of the three readings of device 32CAA64C1161ED99, trip 3, at 07:37:06Z, 07:37:11Z and 07:37:20Z each get one row with `land_use_type_id` = 2 (major_road). Positions of the 5 rows above have no row (all flags 0).

**MEASUREMENT**

| measurement_id | trajectory_id | location_id | measured_at | pm25 |
|---|---|---|---|---|
| 1 | 1 | 1 | 2021-09-01 05:34:15 | 83.34 |
| 2 | 1 | 2 | 2021-09-01 05:34:20 | 82.87 |
| 3 | 1 | 3 | 2021-09-01 05:37:40 | 78.53 |
| 4 | 1 | 4 | 2021-09-01 05:37:56 | 80.2 |
| 5 | 1 | 5 | 2021-09-01 05:38:00 | 79.21 |

(Other kept columns: `speed`, `reading_count`, `time_diff`, `baseline_15`, `baseline_day`, see the data dictionary.)

## 4. Assumptions to verify in Phase IV
1. `time_diff` is the gap since the previous reading (unit to confirm; 3 values missing).
2. `pm25_detrended_comb` can be recomputed from the baselines.
3. Positions are compared as the exact text of `lat` and `lon`; after cleaning, check again that each position still has one tile and one flag set.

## 5. Field mapping (raw field → target)

| # | Raw field | Target table.column | Conversion / reason |
|---|---|---|---|
| 1 | lat | LOCATION.latitude | text → NUMBER |
| 2 | lon | LOCATION.longitude | text → NUMBER |
| 3 | pm25 | MEASUREMENT.pm25 | text → NUMBER; 104 zero values and 1 at the 499.99 ceiling to review |
| 4 | Date | dropped | Same as `datetime`; stored as a number like `20210901.0` |
| 5 | Time | dropped | Same as `datetime`; integer HHMMSS with leading zeros lost (73415 = 07:34:15) |
| 6 | device | DEVICE.serial_number | one row per distinct serial; MEASUREMENT reaches it through TRAJECTORY |
| 7 | Speed | MEASUREMENT.speed | text → NUMBER; -1.0 (196 rows) → NULL; values above 200 (22 rows) to review |
| 8 | Date_ft | dropped | Same date as `datetime` (local) |
| 9 | Time_ft | dropped | Local time, 2 hours ahead of UTC `datetime` |
| 10 | datetime | MEASUREMENT.measured_at | text with `Z` → TIMESTAMP |
| 11 | count | MEASUREMENT.reading_count | text → NUMBER |
| 12 | time_diff | MEASUREMENT.time_diff | text → NUMBER; 3 missing → NULL |
| 13 | trajectory_id | TRAJECTORY.trajectory_no | text → NUMBER; unique only together with the device |
| 14 | baseline_15 | MEASUREMENT.baseline_15 | text → NUMBER |
| 15 | baseline_day | MEASUREMENT.baseline_day | text → NUMBER |
| 16 | pm25_detrended_15 | dropped | computed: pm25 − baseline_15 |
| 17 | pm25_detrended_day | dropped | computed: pm25 − baseline_day |
| 18 | pm25_detrended_comb | dropped | computed from the baselines (confirm; if it can't be recomputed, keep it in MEASUREMENT) |
| 19 | tile_id | LOCATION.tile_id | text → NUMBER |
| 20 | industrial | LOCATION_LAND_USE (type = industrial) | flag 1 → one row |
| 21 | major.road | LOCATION_LAND_USE (type = major_road) | flag 1 → one row |
| 22 | res.road | LOCATION_LAND_USE (type = res_road) | flag 1 → one row |
