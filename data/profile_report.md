# Profile of `data\raw\kigali_pm25_subset.csv`

- Rows (records): **505,947**
- Columns: **22**
- MD5 checksum: `3b0f370d28a1057c44f032044ed067cf`
- Exact duplicate rows: **0**

## First 5 rows

| lat | lon | pm25 | Date | Time | device | Speed | Date_ft | Time_ft | datetime | count | time_diff | trajectory_id | baseline_15 | baseline_day | pm25_detrended_15 | pm25_detrended_day | pm25_detrended_comb | tile_id | industrial | major.road | res.road |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| -1.969323 | 30.087935 | 83.34 | 20210901 | 73415 | SPS30_SN:32CAA64C1161ED99 | 0.8 | 2021-09-01 | 07:34:15 | 2021-09-01T05:34:15Z | 1 |  | 1 | 83.34 | 83.34 | 0 | 0 | 0 | 35950 | 0 | 0 | 0 |
| -1.969313 | 30.087939 | 82.87 | 20210901 | 73420 | SPS30_SN:32CAA64C1161ED99 | 0.2 | 2021-09-01 | 07:34:20 | 2021-09-01T05:34:20Z | 1 | 1 | 1 | 82.96 | 82.96 | -0.0899999999999892 | -0.0899999999999892 | -0.0899999999999892 | 35950 | 0 | 0 | 0 |
| -1.969309 | 30.087907 | 78.53 | 20210901 | 73740 | SPS30_SN:32CAA64C1161ED99 | 1.8 | 2021-09-01 | 07:37:40 | 2021-09-01T05:37:40Z | 1 | 1 | 1 | 82.87 | 82.87 | -4.34 | -4.34 | -4.34 | 35950 | 0 | 0 | 0 |
| -1.969295 | 30.087919 | 80.2 | 20210901 | 73756 | SPS30_SN:32CAA64C1161ED99 | 4.3 | 2021-09-01 | 07:37:56 | 2021-09-01T05:37:56Z | 1 | 1 | 1 | 82.69 | 82.69 | -2.49 | -2.49 | -2.49 | 35950 | 0 | 0 | 0 |
| -1.969308 | 30.087915 | 79.21 | 20210901 | 73800 | SPS30_SN:32CAA64C1161ED99 | 1.3 | 2021-09-01 | 07:38:00 | 2021-09-01T05:38:00Z | 1 | 1 | 1 | 80.33 | 80.33 | -1.12 | -1.12 | -1.12 | 35950 | 0 | 0 | 0 |

## Quality counts per column

| Column | Missing/empty | Distinct values | Numeric values | Non-numeric text | Looks like text-stored dates | Min | Max | Negative values |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| lat | 0 | 77,847+ | 505,947 | 0 | 0 | -2.16 | -1.85366 | 505,947 |
| lon | 0 | 43,086 | 505,947 | 0 | 0 | 29.9002 | 30.2499 | 0 |
| pm25 | 0 | 22,843 | 505,947 | 0 | 0 | 0 | 499.99 | 0 |
| Date | 0 | 20 | 505,947 | 0 | 0 | 2.02109e+07 | 2.02109e+07 | 0 |
| Time | 0 | 59,666+ | 505,947 | 0 | 0 | 147 | 235959 | 0 |
| device | 0 | 17 | 0 | 505,947 | 0 |  |  | 0 |
| Speed | 0 | 547 | 505,947 | 0 | 0 | -1 | 1316.8 | 196 |
| Date_ft | 0 | 20 | 0 | 505,947 | 505,947 |  |  | 0 |
| Time_ft | 0 | 59,666+ | 0 | 505,947 | 505,947 |  |  | 0 |
| datetime | 0 | 194,631+ | 0 | 505,947 | 505,947 |  |  | 0 |
| count | 0 | 13 | 505,947 | 0 | 0 | 1 | 13 | 0 |
| time_diff | 3 | 175 | 505,944 | 0 | 0 | 1 | 280828 | 0 |
| trajectory_id | 0 | 103 | 505,947 | 0 | 0 | 1 | 103 | 0 |
| baseline_15 | 0 | 16,349 | 505,947 | 0 | 0 | 0.05 | 404.295 | 0 |
| baseline_day | 0 | 7,426 | 505,947 | 0 | 0 | 16.85 | 83.34 | 0 |
| pm25_detrended_15 | 0 | 42,072 | 505,947 | 0 | 0 | -221.8 | 478.91 | 255,194 |
| pm25_detrended_day | 0 | 33,148 | 505,947 | 0 | 0 | -59.99 | 479.65 | 254,709 |
| pm25_detrended_comb | 0 | 61,281+ | 505,947 | 0 | 0 | -91.3975 | 474.165 | 262,163 |
| tile_id | 0 | 5,106 | 505,947 | 0 | 0 | 387 | 57023 | 0 |
| industrial | 0 | 2 | 505,947 | 0 | 0 | 0 | 1 | 0 |
| major.road | 0 | 2 | 505,947 | 0 | 0 | 0 | 1 | 0 |
| res.road | 0 | 2 | 505,947 | 0 | 0 | 0 | 1 | 0 |

## Reading the table
- **Missing/empty**: blank cells or NA/null markers.
- **Numeric values** vs **Non-numeric text**: a number column should have ~0 non-numeric text; a few stray text cells in a number column (e.g. 'error') are a type problem to clean in Phase IV.
- **Looks like text-stored dates**: non-numeric values that parse as dates (a column of timestamps stored as text).
- **Distinct values**: a low count (e.g. 10 sensors across millions of rows) marks a column that probably becomes its own table.
- Do NOT fix anything yet; Phase II only reports counts. Cleaning is Phase IV.
