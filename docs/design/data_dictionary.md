# Data Dictionary (logical design, no Oracle types or sizes)

Notation: **PK** primary key, **FK** foreign key, **UK** unique. "Required" means the value must always be present.

## DEVICE: one air sensor (17 rows in the data)
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| device_id | Surrogate identifier of the sensor | Yes | Yes | PK |
| serial_number | Sensor serial from raw `device` (e.g. `SPS30_SN:32CAA64C1161ED99`) | Yes | Yes | UK |

## TRAJECTORY: one trip made by one sensor (813 trips in the data)
The raw `trajectory_id` restarts for each device, so a trip is identified by the pair (device, trip number).
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| trajectory_id | New surrogate identifier of the trip | Yes | Yes | PK |
| device_id | Sensor that made the trip | Yes | Unique together with trajectory_no | FK → DEVICE |
| trajectory_no | Trip number from the raw `trajectory_id` | Yes | Unique together with device_id | |

## LOCATION: one GPS position (495,571 distinct positions in the data)
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| location_id | Surrogate identifier of the position | Yes | Yes | PK |
| latitude | GPS latitude in degrees (raw `lat`) | Yes | Unique together with longitude | |
| longitude | GPS longitude in degrees (raw `lon`) | Yes | Unique together with latitude | |
| tile_id | Grid tile containing the position (raw `tile_id`) | Yes | No | |

## LAND_USE_TYPE: kinds of land use near a position (3 rows)
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| land_use_type_id | Surrogate identifier | Yes | Yes | PK |
| name | `industrial`, `major_road` or `res_road` | Yes | Yes | UK |

## LOCATION_LAND_USE: land-use types present at a position (junction)
One row for each raw flag equal to 1 (`industrial`, `major.road`, `res.road`).
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| location_id | The position | Yes | Part of PK | PK, FK → LOCATION |
| land_use_type_id | The land-use type present there | Yes | Part of PK | PK, FK → LAND_USE_TYPE |

## MEASUREMENT: one PM2.5 reading (505,947 rows in the stored file)
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| measurement_id | Surrogate identifier of the reading | Yes | Yes | PK |
| trajectory_id | Trip the reading belongs to | Yes | Unique together with measured_at | FK → TRAJECTORY |
| location_id | Position where the reading was taken | Yes | No | FK → LOCATION |
| measured_at | Moment of the reading in UTC (raw `datetime`) | Yes | Unique together with trajectory_id | |
| pm25 | PM2.5 concentration in µg/m³ | Yes | No | |
| speed | Speed when read; `-1` in the raw file means no value | No | No | |
| reading_count | Raw `count`: integer 1 to 13 | Yes | No | |
| time_diff | Raw `time_diff` (gap since previous reading, unit to confirm); 3 missing | No | No | |
| baseline_15 | 15-minute baseline PM2.5 level | Yes | No | |
| baseline_day | Daily baseline PM2.5 level | Yes | No | |

## Relationships (crow's foot, see erd.png)
| Relationship | Cardinality | Optionality |
|---|---|---|
| DEVICE – TRAJECTORY | one to many | A device may have no trip; a trip has exactly one device |
| TRAJECTORY – MEASUREMENT | one to many | A trip has at least one measurement; a measurement belongs to exactly one trip |
| LOCATION – MEASUREMENT | one to many | A position may have no measurement; a measurement has exactly one position |
| LOCATION – LAND_USE_TYPE | many to many (via LOCATION_LAND_USE) | A position may have no land-use type; a type may apply to no position |
