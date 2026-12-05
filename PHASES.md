# AirPulse Kigali – Capstone index (Shema Christian, ID 29799, Group C)

Oracle 21c, PDB `c_29799_shema_airpulse_db`, schema `SHEMA_ADMIN`. Phases in order:

| Phase | Topic | Where to look |
|---|---|---|
| I | Business process modeling | [docs/business_process](docs/business_process) (see the Phase I section of the main README) |
| II | Data sourcing and normalization | [data](data), [docs/design](docs/design) (normalization, data dictionary, ERD) |
| III | Database setup | [database/setup](database/setup), screenshots `task2`, `task4`, `task5`, `task6` in [screenshots](screenshots) |
| IV | Tables, constraints, indexes, views, loading | [database/ddl](database/ddl), [database/dml](database/dml), [database/tests](database/tests), [queries](queries), screenshots `phase4_*` |
| V | PL/SQL development | [plsql/README.md](plsql/README.md), [plsql](plsql), [tests](tests), [tests/results](tests/results), screenshots `phase5_*` |

Phase V run order: `plsql/setup` -> `plsql/packages/01` -> `plsql/functions` -> `plsql/procedures` -> `plsql/packages/02` -> `plsql/analytics` -> `tests`.
