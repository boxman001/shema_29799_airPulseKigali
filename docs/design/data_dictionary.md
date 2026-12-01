# Data Dictionary (logical design, no Oracle types or sizes)

Notation: **PK** primary key, **FK** foreign key, **UK** unique. "Required" means the value must always be present.

## DEVICE: one air sensor (17 rows in the data)
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| device_id | Surrogate identifier of the sensor | Yes | Yes | PK |
| serial_number | Sensor serial from raw `device` (e.g. `SPS30_SN:32CAA64C1161ED99`) | Yes | Yes | UK |

## TRAJECTORY: one trip made by one sensor
The raw `trajectory_id` restarts for each device (83 of its 103 values occur under more than one device), so a trip is identified by the pair (device, trip number).
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| trajectory_id | New surrogate identifier of the trip | Yes | Yes | PK |
| device_id | Sensor that made the trip | Yes | Unique together with trajectory_no | FK → DEVICE |
| trajectory_no | The trip number from the raw `trajectory_id` (1 to 103) | Yes | Unique together with device_id | |

## LAND_USE_TYPE: kinds of land use near a reading (3 rows)
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| land_use_type_id | Surrogate identifier | Yes | Yes | PK |
| name | `industrial`, `major_road` or `res_road` | Yes | Yes | UK |

## MEASUREMENT: one PM2.5 reading (505,947 rows in the stored file)
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| measurement_id | Surrogate identifier of the reading | Yes | Yes | PK |
| trajectory_id | Trip the reading belongs to | Yes | No | FK → TRAJECTORY |
| measured_at | Moment of the reading in UTC (raw `datetime`) | Yes | Unique together with trajectory_id (to verify) | |
| latitude | GPS latitude in degrees | Yes | No | |
| longitude | GPS longitude in degrees | Yes | No | |
| pm25 | PM2.5 concentration in µg/m³ | Yes | No | |
| tile_id | Grid tile identifier of the reading's position (raw `tile_id`) | Yes | No | |
| speed | Speed when read; `-1` in the raw file means no value | No | No | |
| reading_count | Raw `count`: integer 1 to 13 | Yes | No | |
| time_diff | Raw `time_diff` (gap since previous reading, unit to confirm); 3 missing | No | No | |
| baseline_15 | 15-minute baseline PM2.5 level | Yes | No | |
| baseline_day | Daily baseline PM2.5 level | Yes | No | |

## MEASUREMENT_LAND_USE: land-use types present at a reading (junction)
One row for each raw flag equal to 1 (`industrial` 553, `major.road` 240,414, `res.road` 38,411 rows).
| Column | Meaning | Required | Unique | Key |
|---|---|---|---|---|
| measurement_id | The reading | Yes | Part of PK | PK, FK → MEASUREMENT |
| land_use_type_id | The land-use type present | Yes | Part of PK | PK, FK → LAND_USE_TYPE |

## Relationships (crow's foot, see erd.png)
| Relationship | Cardinality | Optionality |
|---|---|---|
| DEVICE – TRAJECTORY | one to many | A device may have no trip; a trip has exactly one device |
| TRAJECTORY – MEASUREMENT | one to many | A trip has at least one measurement; a measurement belongs to exactly one trip |
| MEASUREMENT – LAND_USE_TYPE | many to many (via MEASUREMENT_LAND_USE) | A reading may have no land-use type; a type may apply to no reading |

## Why there is no TILE table
`tile_id` is a single value with no attributes of its own. The land-use flags are not a property of the tile: 3,664 tiles have more than one flag combination in the data. A one-column table would add nothing, so `tile_id` stays in MEASUREMENT.
