# Development progress log

Running record of the development work, kept as we go. This feeds the report: the failures feed section 7 (failed attempts) and the entries feed section 8 (step log).

**What to log:** every development action that changes a result (a service, a schema, a connector, a script, a test run). For each one record what you did, what worked, and what failed, with the error and what you changed to fix it. "Everything worked the first time" is not a credible answer in the report, so write the dead ends down when they happen, not at the end.

**What not to log:** documentation edits (this file, `docs/`, `README.md`). Changing docs is not a development action that influences the result.

**Convention:** entries sorted ascending — oldest first, newest at the bottom of each student's section. One entry per sitting or per step. Keep the entry short; paste long command output or logs into the report, not here.

Entry template:

```
### <date> — Step <n>: <short title>
- Did: <what you changed or ran>
- Worked: <what came out right>
- Failed: <error seen, and the fix / what you changed>  (omit if nothing failed)
- Evidence: <where the proof lives: a command output, a log line, a file>
```

---

## Student 1 — source owner (DBMS1: PostgreSQL)

Owns: the DBMS1 service and its CDC configuration; the Assignment 1 database (schema, initial load, timeline); `connectors/source.json`; the replay command. Steps 1, 2, and the source side of 4; failure tests 1 to 3.

<!-- oldest first; add new entries at the bottom -->

### 2026-12-20 — Step 0: ran the demo, pipeline works end to end
- Did: ran the full demo from a clean state — `make up`, `make register-mysql2pg`, `make status`, `make topics`, `make replay`, `make three-answers`, `make verify`, and inspected change events with `scripts/consume.sh`.
- Worked: both connectors and tasks RUNNING; the three `a1.university.*` topics present; three answers Rusu/Pop/Rusu on both engines; `make verify` reported ALL TABLES MATCH; change events show `op=r` (snapshot) and `op=u`/`op=c` (replay).
- Failed: two helper fixes needed to run on this machine — `scripts/status.sh` raised a Python 3.12+ f-string SyntaxError (bound the dict values to plain variables); the `verify` service command in `docker-compose.yml` failed in the container shell as a folded YAML string (switched it to an exec-form `sh -c` list).
- Evidence: `make status` output; `make verify` ALL TABLES MATCH; one full `ward_head_version` change event.

### 2026-12-20 — Step 1: PostgreSQL as DBMS1 source with the Assignment 1 database
- Did: pointed the postgres service at the `football` database (schema + healthcheck), kept `wal_level=logical`. Removed the demo target init files and added the source init scripts: `01_cdc_user.sql` (debezium LOGIN REPLICATION role), `10_schema.sql` (copied from Assignment 1 `01_schema.sql`, tables in the `public` schema), `11_data.sql` (copied from Assignment 1 `02_data.sql`). Kept `timeline/03_timeline.sql` outside init for the step 4 replay.
- Worked: `make reset && make up` built the database cleanly; `\dt public.*` shows all 8 tables and row counts match Assignment 1 (6 clubs, 10 coaches, 64 players, 64 player_versions, 60 contracts, 6 head coaches, 6 named_periods, 1 tx_registry).
- Failed: converted the transaction-time columns from `TIMESTAMPTZ(6)` to `TIMESTAMP(6)` (and `tt_end()`/`sim_now()` to return `timestamp`) because the project requires no-time-zone transaction time; values stay the same UTC instants.
- Evidence: `\dt public.*` output; the per-table row counts after the initial load.

### 2026-12-20 — Step 2: PostgreSQL CDC-ready and the source connector
- Did: confirmed CDC prerequisites on the running Postgres (`wal_level=logical`, `max_replication_slots=10`, `max_wal_senders=10`; the `debezium` role has LOGIN + REPLICATION and SELECT on all tables). Wrote `connectors/source.json` from `connectors/postgres-source.json`: `PostgresConnector`, `plugin.name=pgoutput`, `topic.prefix=a1`, `schema.include.list=public`, `database.dbname=football`, `snapshot.mode=initial`, `time.precision.mode=adaptive_time_microseconds`, `decimal.handling.mode=precise`.
- Worked: `scripts/register.sh connectors/source.json` → `src-postgres-football` RUNNING with task0 RUNNING; `make topics` shows all 8 `a1.public.*` topics (one per table), so the initial snapshot published every table.
- Failed: first try used `publication.autocreate.mode=filtered`; the task FAILED with `must be owner of table club` — `CREATE PUBLICATION ... FOR TABLE` requires table ownership and `debezium` only has SELECT. Fix: create the publication `a1_pub` in `10_schema.sql` as the owner (postgres) and set `publication.autocreate.mode=disabled` so the connector just uses it.
- Evidence: `make status` RUNNING; `make topics` list of `a1.public.*`; the publication `a1_pub` in `pg_publication_tables`.


---

## Student 2 — target owner (DBMS2: MySQL)

Owns: the DBMS2 service; the schema translation; `connectors/sink.json`; `scripts/verify.py`; the measurements. Step 3, and the verification/measurement side of 4; failure tests 4 to 6.

<!-- oldest first; add new entries at the bottom -->

### 2026-12-22 — Step 3: MySQL target schema and sink direction
- Did: changed MySQL from the demo source to the `target` database, removed the demo ward tables, added `10_target_schema.sql` for all eight PostgreSQL tables, and kept `latency_probe` for step 4.
- Worked: translated keys, `TIMESTAMP(6)` to `DATETIME(6)`, `NUMERIC(p,s)` to `DECIMAL(p,s)`, enum-like text with CHECK constraints, and separate indexes; target tables have no foreign keys or generated keys.
- Did: switched `postgres-source.json` to `database.dbname=football`, `topic.prefix=a1`, and a pre-created publication; switched `mysql-sink.json` to `a1.public.*` topics and the MySQL target JDBC URL.
- Did: reversed `scripts/verify.py` and `scripts/replay.sh` for PostgreSQL source/MySQL target; verification compares common columns so MySQL's extra latency `arrived` column is ignored.
- Failed: runtime validation is pending; the current Windows terminal has neither Docker on PATH nor an installed WSL distribution.
- Evidence: updated compose, target init files, source/sink connector JSON, replay script and verifier; Python syntax and VS Code diagnostics pass.

### 2026-12-22 — Step 4: startup validation blocked by folder sharing
- Did: started Docker Desktop, validated the Compose file, parsed the source and sink connector JSON, and compiled `scripts/verify.py`.
- Worked: Docker Engine responds; no prior project containers or named volumes existed before startup.
- Failed: `docker compose up -d` was stopped because Docker Desktop reported `user declined directory sharing` for the project directory on `D:`. PostgreSQL did not start, so connectors, snapshot, replay, verification, Q0/Q6, orphan checks and latency measurements remain unrun.
- Evidence: Compose output with the directory-sharing error; `docker compose ps -a` shows only `Created` containers; JSON parsing and Python compilation succeeded.
