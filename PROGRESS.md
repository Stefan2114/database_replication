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
- Did: pointed the postgres service at the `university` database (schema + healthcheck), kept `wal_level=logical`. Removed the demo target init files and added the source init scripts: `01_cdc_user.sql` (debezium LOGIN REPLICATION role + CREATE on db), `10_schema.sql` (copied from Assignment 1 `01_schema.sql`, keeping the `football` schema), `11_data.sql` (copied from Assignment 1 `02_data.sql`). Kept `timeline/03_timeline.sql` outside init for the step 4 replay.
- Worked: `make reset && make up` built the database cleanly; `\dn` shows the `football` schema, `\dt football.*` shows all 8 tables, and row counts match Assignment 1 (6 clubs, 10 coaches, 64 players, 64 player_versions, 60 contracts, 6 head coaches, 6 named_periods, 1 tx_registry).
- Failed: changed the CDC role setup for the `football` schema — the demo's debezium role granted SELECT on `public`, but my tables live in `football`, so SELECT is granted on `football` at the end of `10_schema.sql` (after the schema's DROP/CREATE). Also converted the transaction-time columns from `TIMESTAMPTZ(6)` to `TIMESTAMP(6)` (and `tt_end()`/`sim_now()` to return `timestamp`) because the project requires no-time-zone transaction time; values stay the same UTC instants.
- Evidence: `\dn` and `\dt football.*` output; the per-table row counts after the initial load.


---

## Student 2 — target owner (DBMS2: MySQL)

Owns: the DBMS2 service; the schema translation; `connectors/sink.json`; `scripts/verify.py`; the measurements. Step 3, and the verification/measurement side of 4; failure tests 4 to 6.

<!-- oldest first; add new entries at the bottom -->
