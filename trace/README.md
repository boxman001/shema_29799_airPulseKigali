# Phase VI – SQL Trace and TKPROF

Two transactions are traced (SQL Trace event 10046, level 8) and formatted with TKPROF:

| File | Transaction |
|---|---|
| `01_trace_tx1_single_insert.sql` | Transaction 1: store one reading through `proc_add_measurement` (includes the trigger and the audit row) and COMMIT |
| `02_trace_tx2_batch_refresh.sql` | Transaction 2: `pkg_airpulse_ops.refresh_trip_summary` for all 813 trips (reads 505,947 readings) and COMMIT |

Formatted output files (created with TKPROF, see the guide in the Phase VI run steps):

- `tx1_tkprof.txt`
- `tx2_tkprof.txt`

TKPROF command (run in PowerShell, replace the trace file path printed by the script):

    tkprof "<trace file of transaction 1>" "tx1_tkprof.txt" sys=no sort=prsela,exeela,fchela
    tkprof "<trace file of transaction 2>" "tx2_tkprof.txt" sys=no sort=prsela,exeela,fchela

The comparison and conclusions are in `docs/phase6_report.pdf` (question 4).
