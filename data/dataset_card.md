# Dataset Card: Kigali mobile PM2.5 measurements

## 1. Source
- **Name:** Kigali-Data-Processed.csv (mobile PM2.5 sensor trajectories, Kigali, Rwanda)
- **Source link:** `https://zenodo.org/records/15206350 (DOI 10.5281/zenodo.15206350)`
- **Licence:** `Creative Commons Attribution 4.0 International (CC BY 4.0)`
- **Date collected (downloaded):** `2026-12-01`
- **Measurement period in the data:** 2021-09-01 to 2021-09-20 (20 distinct dates)

## 2. Format and size
- **Format:** CSV, comma-separated, UTF-8, one header row.
- **Original file:** 337,546,550 bytes (337.5 MB).
- **Original row count:** 2,023,786 data rows, 22 columns.
- **File stored in this repo:** `data/raw/kigali_pm25_subset.csv`, **505,947 records**, 22 columns, 84.4 MB.
- **How the stored file was made:** `make_subset.py` copies the header and every 4th row of the original (2,023,786 rows → 505,947 rows), in order. No value was changed. The original is too big for GitHub's 100 MB limit. The original file is still unchanged on the author's computer.

## 3. What one record represents
One reading from a mobile low-cost air sensor (SPS30): the PM2.5 concentration (µg/m³) measured by one device at one GPS position at one moment, with the grid tile and nearby land-use flags (industrial, major road, residential road) for that position.

## 4. Personal data
No names, phone numbers or ID numbers. Device serial numbers (`SPS30_SN:...`) identify sensors, not people. 17 distinct devices.

## 5. Quality check (counts only, nothing fixed yet)
Checked on the stored file with `profile_raw.py` (full output in `data/profile_report.md`).

| Check | Result |
|---|---|
| Records | 505,947 |
| Columns | 22 |
| Exact duplicate rows | 0 |
| Rows with wrong number of fields | 0 |
| Blank/NA values (all 22 columns) | 0 |
| `Date` stored as a number with a decimal (e.g. `20210901.0`), not a DATE | 505,947 rows, 20 distinct dates |
| `Time` stored as a number, leading zeros lost (HHMMSS; min value 147 means 00:01:47) | 505,947 rows |
| Same moment stored 5 ways (`Date`, `Time`, `Date_ft`, `Time_ft`, `datetime`) | 5 columns for one timestamp |
| `datetime` is UTC text with a `Z` suffix; `Time_ft` is local time (2 hours ahead) | 505,947 rows |
| `Date_ft`, `Time_ft`, `datetime` stored as text | 505,947 rows each |
| `pm25` range | 0.0 to 499.99 |
| `pm25` equal to 0.0 (suspect sensor reading) | 104 rows |
| `pm25` at the 499.99 ceiling | 1 row |
| `Speed` equal to -1.0 (looks like a "no value" marker) | 196 rows |
| `Speed` above 200 (implausible; maximum is 1316.8) | 22 rows |
| `count` (readings per tile/step) | integer 1 to 13 |
| `industrial`, `major.road`, `res.road` | 0/1 flags: 553 industrial, 240,414 major road, 38,411 residential road |
| Distinct devices | 17 |
| Distinct `tile_id` values | 2000+ (profiler cap) |
| Column names with a dot (`major.road`, `res.road`) or mixed case (`Date`, `Speed`) | 5 columns |

## 6. Known limits
- All data is from 20 days in September 2021.
- Cleaning is deliberately postponed to Phase IV.

## 7. Attribution
Kigali PM2.5 Dataset OpenSeneca September 2021 (v1, 13 April 2025), by Niál Perry, Peter Pihlmann Pedersen, Charles Nicklas Christensen, Emanuel Nussli, Sanelma Heinonen, Lorena Gordillo Dagallier, Raphaël Philippe Bernard Jacquat, Sebastian Horstmann and Christoph Franck. Zenodo, DOI 10.5281/zenodo.15206350, CC BY 4.0.

