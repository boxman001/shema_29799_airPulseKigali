# Phase V – Window-function results and what they mean

Name: Shema Christian · Student ID: 29799 · Group: C · Project: AirPulse Kigali (airpulse)
Run as `SHEMA_ADMIN` in the PDB `C_29799_SHEMA_AIRPULSE_DB`, on 2026-12-05 (times printed by each script's `RUN_TIME`).
Data: 505,947 readings, 17 devices, 20 days (2021-09-01 to 2021-09-20). The stored file keeps every 4th row of the original, so counts are one quarter of the original counts.

---

## 1. RANK: which sensors measured the most polluted air? (`01_rank_devices_by_pm25.sql`, run 13:18:57)

| Rank | Device | Readings | Avg PM2.5 | Category |
|---:|---|---:|---:|---|
| 1 | SPS30_SN:F65D8DE467D7DAE9 | 28,827 | 50.92 | Unhealthy for Sensitive |
| 2 | SPS30_SN:F6FEAD8A526C0870 | 75,409 | 50.24 | Unhealthy for Sensitive |
| 3 | SPS30_SN:CBD784FAE4B5D131 | 29,112 | 47.75 | Unhealthy for Sensitive |
| 4 | SPS30_SN:F065B6D1B323911D | 51,805 | 47.23 | Unhealthy for Sensitive |
| 5 | SPS30_SN:29108052BD35C096 | 23,182 | 47.01 | Unhealthy for Sensitive |
| 6 | SPS30_SN:A5751625E3588897 | 36,647 | 46.59 | Unhealthy for Sensitive |
| 7 | SPS30_SN:663011FDC9D1409F | 3,262 | 46.06 | Unhealthy for Sensitive |
| 8 | SPS30_SN:32CAA64C1161ED99 | 55,062 | 44.96 | Unhealthy for Sensitive |
| 9 | SPS30_SN:24F3995FEC1F4A3E | 44,767 | 44.73 | Unhealthy for Sensitive |
| 10 | SPS30_SN:D96B7494F8124B0E | 38,885 | 40.47 | Unhealthy for Sensitive |
| 11 | SPS30_SN:901C193F1C158D18 | 16,955 | 39.55 | Unhealthy for Sensitive |
| 12 | SPS30_SN:49C222F4101C9821 | 43,489 | 38.94 | Unhealthy for Sensitive |
| 13 | SPS30_SN:71DF82642206E88E | 26,758 | 38.70 | Unhealthy for Sensitive |
| 14 | SPS30_SN:F3ED48CC73567D94 | 13,950 | 35.68 | Unhealthy for Sensitive |
| 15 | SPS30_SN:A9F6C9E47BE901F3 | 14,304 | 34.71 | Moderate |
| 16 | SPS30_SN:3EB2A712168D6DEF | 1,182 | 27.20 | Moderate |
| 17 | SPS30_SN:9FDAE5E88BB6CC57 | 2,351 | 18.58 | Moderate |

**What it tells us.** 14 of the 17 devices have an average above 35.4 µg/m³, so the typical air along the measured routes falls in the "Unhealthy for Sensitive" band. The two highest devices (50.92 and 50.24) are about 2.7 times the cleanest (18.58).
**Decision.** Inspect the routes of ranks 1–6 first (all above 46). Treat ranks 16 and 17 with care: they have only 1,182 and 2,351 readings, so their low averages may reflect the short or lucky routes they covered and not clean air. Rank 7 has only 3,262 readings for the same reason.

---

## 2. LAG: biggest jumps between consecutive readings (`02_lag_pm25_spikes.sql`, run 13:20:56)

The longest trip is trip 423 (all 15 largest changes are on 2021-09-04). Top changes:

| Time | Previous | PM2.5 | Change |
|---|---:|---:|---:|
| 12:39:34 | 490.07 | 21.73 | -468.34 |
| 16:03:57 | 481.73 | 97.05 | -384.68 |
| 11:12:37 | 402.23 | 24.67 | -377.56 |
| 07:12:35 | 17.02 | 394.10 | +377.08 |
| 04:42:21 | 63.63 | 406.91 | +343.28 |
| 07:10:47 | 15.78 | 357.91 | +342.13 |
| 07:11:06 | 45.36 | 372.94 | +327.58 |
| 12:39:08 | 165.71 | 490.07 | +324.36 |
| 08:08:51 | 29.73 | 331.57 | +301.84 |
| 07:10:58 | 346.50 | 45.36 | -301.14 |
| 15:44:11 | 119.60 | 402.80 | +283.20 |
| 03:14:37 | 91.92 | 370.06 | +278.14 |
| 07:12:44 | 394.10 | 124.84 | -269.26 |
| 16:03:50 | 213.29 | 481.73 | +268.44 |
| 13:43:38 | 77.72 | 336.68 | +258.96 |

**What it tells us.** Inside one trip, PM2.5 repeatedly jumps by 260–470 µg/m³ from one reading to the next, and falls back within seconds. For example around 12:39 the values go 165.71 → 490.07 → 21.73 within 26 seconds, and around 07:10–07:12 they go 15.78 → 357.91 → ... → 45.36 → 372.94 → 17.02 → 394.10. A few readings sit near the 499.99 ceiling seen in Phase II.
**Decision.** Such short, extreme peaks are either a nearby source (a passing diesel vehicle, burning) or a sensor/GPS fault. Before they are used in averages or maps, check the position and speed of those readings. The Phase V function `fn_is_valid_pm25` only rejects values outside 0–1000, so a rule that flags changes above about 250 µg/m³ between neighbouring readings should be added for review.

---

## 3. LEAD: longest silences before the next reading (`03_lead_time_gaps.sql`, run 13:23:16)

| Trip | Device | From | To | Gap (min) |
|---:|---|---|---|---:|
| 383 | …D96B7494F8124B0E | 2021-09-13 07:50:09 | 2021-09-13 10:09:20 | 139.2 |
| 682 | …A9F6C9E47BE901F3 | 2021-09-13 12:10:39 | 2021-09-13 13:58:14 | 107.6 |
| 433 | …49C222F4101C9821 | 2021-09-07 05:55:34 | 2021-09-07 07:31:23 | 95.8 |
| 90 | …D96B7494F8124B0E | 2021-09-13 17:30:06 | 2021-09-13 19:03:47 | 93.7 |
| 6 | …29108052BD35C096 | 2021-09-06 11:25:12 | 2021-09-06 12:53:40 | 88.5 |
| 775 | …CBD784FAE4B5D131 | 2021-09-07 05:39:39 | 2021-09-07 07:07:46 | 88.1 |
| 695 | …F065B6D1B323911D | 2021-09-04 10:49:55 | 2021-09-04 12:14:26 | 84.5 |
| 41 | …71DF82642206E88E | 2021-09-12 12:59:33 | 2021-09-12 14:20:06 | 80.6 |
| 717 | …F6FEAD8A526C0870 | 2021-09-18 13:10:50 | 2021-09-18 14:24:34 | 73.7 |
| 496 | …F065B6D1B323911D | 2021-09-09 08:29:59 | 2021-09-09 09:43:39 | 73.7 |
| 303 | …F3ED48CC73567D94 | 2021-09-20 12:19:13 | 2021-09-20 13:32:42 | 73.5 |
| 176 | …CBD784FAE4B5D131 | 2021-09-06 07:13:41 | 2021-09-06 08:25:54 | 72.2 |
| 122 | …24F3995FEC1F4A3E | 2021-09-07 09:45:39 | 2021-09-07 10:56:53 | 71.2 |
| 311 | …F6FEAD8A526C0870 | 2021-09-01 11:31:36 | 2021-09-01 12:42:00 | 70.4 |
| 609 | …F3ED48CC73567D94 | 2021-09-11 09:14:27 | 2021-09-11 10:23:53 | 69.4 |

**What it tells us.** Inside single trips, a device sometimes records nothing for 69 to 139 minutes (longest: trip 383 of device D96B7494F8124B0E, 139.2 minutes on 2021-09-13). Normal spacing between readings is seconds, and keeping every 4th row cannot create gaps of over an hour, so these are real dropouts or pauses (sensor off, GPS lost, or a stop that the source data did not split into a new trip). Five devices appear twice in the top 15: D96B7494F8124B0E, CBD784FAE4B5D131, F065B6D1B323911D, F6FEAD8A526C0870 and F3ED48CC73567D94.
**Decision.** Those five devices are the first candidates for a maintenance check. For analysis, trips with such a gap should be split at the gap, because one average over a trip then hides more than an hour in which nothing was measured.

---

## 4. Running total and 3-day moving average (`04_running_total_and_moving_average.sql`, run 13:24:55)

| Day | Readings | Running total | Avg PM2.5 | 3-day moving avg |
|---|---:|---:|---:|---:|
| 2021-09-01 | 18,937 | 18,937 | 53.66 | 53.66 |
| 2021-09-02 | 30,069 | 49,006 | 45.78 | 49.72 |
| 2021-09-03 | 19,038 | 68,044 | 53.56 | 51.00 |
| 2021-09-04 | 25,732 | 93,776 | 38.66 | 46.00 |
| 2021-09-05 | 17,678 | 111,454 | 46.29 | 46.17 |
| 2021-09-06 | 26,478 | 137,932 | 47.00 | 43.98 |
| 2021-09-07 | 27,388 | 165,320 | 45.66 | 46.31 |
| 2021-09-08 | 23,202 | 188,522 | 53.80 | 48.82 |
| 2021-09-09 | 24,960 | 213,482 | 57.40 | 52.29 |
| 2021-09-10 | 29,485 | 242,967 | 55.68 | 55.63 |
| 2021-09-11 | 21,645 | 264,612 | 38.78 | 50.62 |
| 2021-09-12 | 26,020 | 290,632 | 37.04 | 43.84 |
| 2021-09-13 | 32,907 | 323,539 | 40.32 | 38.71 |
| 2021-09-14 | 26,880 | 350,419 | 44.75 | 40.70 |
| 2021-09-15 | 28,138 | 378,557 | 43.73 | 42.93 |
| 2021-09-16 | 31,805 | 410,362 | 35.39 | 41.29 |
| 2021-09-17 | 24,657 | 435,019 | 41.64 | 40.26 |
| 2021-09-18 | 26,836 | 461,855 | 44.70 | 40.58 |
| 2021-09-19 | 21,241 | 483,096 | 27.58 | 37.98 |
| 2021-09-20 | 22,851 | 505,947 | 44.52 | 38.93 |

**What it tells us.** The running total ends at 505,947, exactly the number of rows loaded, so no day is missing. Collection ranges from 17,678 readings (2021-09-05) to 32,907 (2021-09-13). The daily average moves between 27.58 (2021-09-19) and 57.40 (2021-09-09). The smoothed 3-day average peaks at 55.63 on 2021-09-10, then drops to about 38–43 for the second half of the month (37.98 on 2021-09-19). The first two moving-average values use fewer than 3 days.
**Decision.** The first ten days were the most polluted period (moving average 44–56); a monitoring team should look at what changed after 2021-09-10 (weather, traffic, or different routes driven) before concluding that air quality improved. The thin days (09-01, 09-03, 09-05) carry fewer readings, so their averages are less reliable than those of 09-13 or 09-16.

---

## 5. DENSE_RANK: which land use is most polluted? (`05_dense_rank_land_use.sql`, run 13:27:42)

| Rank | Land use | Readings | Avg PM2.5 | Above cleanest type | Category |
|---:|---|---:|---:|---:|---|
| 1 | major_road | 240,414 | 48.66 | 15.13 | Unhealthy for Sensitive |
| 2 | res_road | 38,411 | 37.99 | 4.46 | Unhealthy for Sensitive |
| 3 | industrial | 553 | 33.53 | 0.00 | Moderate |

**What it tells us.** Readings taken on major roads average 48.66 µg/m³, which is 15.13 above industrial areas and 10.67 above residential roads. Both road types fall in the "Unhealthy for Sensitive" band. The counts (240,414 and 38,411) match the flag counts profiled in Phase II, which confirms the junction table was loaded correctly.
**Decision.** Traffic measures (emission checks, traffic management) on major roads would address the most polluted land use first, and residential roads come next. The industrial result rests on only 553 readings, so the finding that industrial areas are cleanest is weak and should not drive a decision without more data.
