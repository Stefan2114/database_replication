# Project report — Assignment 1 → CDC with Debezium

**Team:** <name 1> (<role>), <name 2> (<role>)
**Source database:** <whose Assignment 1>, <engine and version> → **Target:** <engine and version>
**Hand-in archive:** a1-sync-<surnames>.zip · **Local Git used:** yes / no · **Demonstration date:** <date>

Fill every section. Where a step has evidence, paste it (text, not screenshots)
in a fenced block and name who produced it. Keep the whole report under 10 pages.

## 1. Work split

Option chosen (A or B) and the table of who owned what. If you kept a local Git
history, paste `git shortlog -sn`; otherwise the step log in section 9 is the record.

## 2. Environment (step 0–2)

| Item | Value | By |
| --- | --- | --- |
| Debezium / Kafka / MySQL / PostgreSQL versions | | |
| `make status` after registration | | |
| Source CDC variables (`log_bin`, `binlog_format`, `binlog_row_image`) | | |
| Debezium privileges and why each is needed | | |
| First change event (one JSON, trimmed) | | |

## 3. Source schema and initial load (step 1)

Tables and row counts after the initial load. Any change you had to make to the
Assignment 1 scripts to run them here, and why.

## 4. Schema translation (step 3)

The translation table for **your** schema (every type that appears), the FK
ordering decision, and — if you also let the sink create the tables — the
differences between the generated DDL and yours.

## 5. Snapshot, replay and verification (step 4)

| Check | Source | Target | Match? | By |
| --- | --- | --- | --- | --- |
| `make verify` after the snapshot | | | | |
| `make verify` after the replay | | | | |
| Q0 integrity view | | | | |
| Q6 three answers | | | | |
| Propagation delay (ms), method | | | | |

## 6. Game day (step 5)

One table row per experiment (at least three):

| Experiment | Expected | Observed (with timestamps / log lines) | Explanation | By |
| --- | --- | --- | --- | --- |

## 7. The change log as transaction time (step 6)

One entity's history from the `*_changelog` table, with `tx_from`/`tx_to` and
`cdc_source_ts_ms` side by side, and two paragraphs relating it to the bitemporal
model of course 2.

## 8. Failed attempts

What did not work, in order, with the error message and what you changed. This
section is graded; "everything worked the first time" is not a credible answer.

## 9. Step log (for grading)

Append one line per step as you go. This is the record I grade from.

| Date | Step | What was done | Who | Evidence location (section / file) | Initials (both) |
| --- | --- | --- | --- | --- |
| | 0 | smoke test | both | §2 | |
| | 1 | | | | |
| | 2 | | | | |
| | 3 | | | | |
| | 4 | | | | |
| | 5.x | | | | |
| | 6 | | | | |
| | 7 (optional) | | | | |
