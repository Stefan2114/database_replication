# Instructions

Work through the steps in order. Each step ends with **evidence** you paste into
`docs/REPORT_TEMPLATE.md`. Commands assume the repository root and Docker Desktop
or Docker Engine 24+ with the Compose plugin.

Decide first which student's Assignment 1 is the source (the **source owner**), and
which engine it is in. If it is MySQL, follow the default direction. If it is
PostgreSQL, use the reverse direction (step 7) — the procedure is symmetric.

---

## Step 0 — Smoke test on the example schema

```bash
make up
make register-mysql2pg
make status            # expect: src-mysql-university RUNNING, sink-postgres-target RUNNING
make topics            # expect: a1, a1.university.ward, a1.university.ward_head_version, a1.university.tx_registry, …
make replay            # examples/ward_head/timeline.sql
make three-answers     # both engines: Rusu / Pop / Rusu
make verify            # ALL TABLES MATCH
```

Look at one change event:

```bash
MAX_MESSAGES=3 scripts/consume.sh a1.university.ward_head_version
```

Find `before`, `after`, `op` (`c`, `u`, `d`, `r`) and `source.ts_ms` in the JSON.
`r` events come from the initial snapshot; `c`/`u` from the replay.

**Evidence:** the output of `make status`, the first event, and `make verify`.

## Step 1 — Put the source owner's schema and initial load in place

```bash
make reset                                   # wipes the smoke-test volumes
cp <A1>/01_schema.sql db/mysql/init/10_schema.sql
cp <A1>/02_data.sql   db/mysql/init/11_data.sql
```

Edit both files so that they start with `USE university;` and contain no
`CREATE DATABASE`. Remove or rename `db/mysql/init/02-source-schema.sql` and
`90-example-ward-head.sql` so the smoke-test tables are not created. Do **not** copy
`03_timeline.sql` here: it is replayed in step 4.

Check two things in the schema before starting:

- every table has a **primary key** (the sink needs it for `record_key` upserts and deletes; Assignment 1 requires one anyway);
- no `TIMESTAMP` columns hold the sentinel (`DATETIME(6)` only — the Assignment 1 checklist).

```bash
make up
docker compose exec mysql mysql -uapp -papp university -e "SHOW TABLES; SELECT COUNT(*) FROM tx_registry;"
```

**Evidence:** `SHOW TABLES` and the row counts after the initial load.

## Step 2 — Confirm the source is CDC-ready

```bash
docker compose exec mysql mysql -uroot -proot -e "SHOW VARIABLES LIKE 'log_bin'; SHOW VARIABLES LIKE 'binlog_format'; SHOW VARIABLES LIKE 'binlog_row_image'; SHOW BINARY LOG STATUS;"
docker compose exec mysql mysql -uroot -proot -e "SHOW GRANTS FOR debezium@'%';"
```

Expected: `log_bin=ON`, `binlog_format=ROW`, `binlog_row_image=FULL`, and the five
privileges from `db/mysql/init/01-debezium-user.sql`. Explain in the report why each
privilege is needed (SELECT and RELOAD for the snapshot, SHOW DATABASES for
discovery, REPLICATION SLAVE and REPLICATION CLIENT for the binlog).

**Evidence:** the variable values and the grants.

## Step 3 — Translate the schema to the target engine (target owner)

Write `db/postgres/init/10_target_schema.sql`: the same tables in PostgreSQL
dialect, **without data**. The translation is a real task; record every decision:

| MySQL | PostgreSQL | Note |
| --- | --- | --- |
| `BIGINT AUTO_INCREMENT` | `BIGINT` (no identity) | the key value comes from the source; never generate it on the target |
| `DATETIME(6)` | `TIMESTAMP(6)` | Debezium sends microseconds since epoch (`MicroTimestamp`), no time zone |
| `DATE` | `DATE` | Debezium sends days since epoch |
| `DECIMAL(12,2)` | `NUMERIC(12,2)` | `decimal.handling.mode=precise` keeps scale |
| `ENUM(...)` | `VARCHAR` or a domain | Debezium sends the string |
| `TINYINT(1)` | `SMALLINT` or `BOOLEAN` | check what the connector emits before deciding |
| `INDEX` inside `CREATE TABLE` | separate `CREATE INDEX` | |
| `CHECK (...)` | `CHECK (...)` | keep them: they will **fail the sink** if the data violates them — which is the point |
| `FOREIGN KEY` | `REFERENCES` | see the ordering note below |

Ordering note: the sink writes tables independently, so a child row may arrive
before its parent during the snapshot. Either create the foreign keys **after** the
snapshot (recommended: keep them in a second file you run by hand), or accept
retries. Write down which you chose and why.

Alternatively, leave the target empty and let `schema.evolution=basic` create the
tables; then compare the generated DDL (`\d ward_head_version` in `psql`) with your
translation and report the differences. Doing both is worth more.

```bash
make reset && make up
docker compose exec postgres psql -U postgres -d target -c '\dt'
```

**Evidence:** the translation table filled in for *your* schema, and `\dt`.

## Step 4 — Snapshot, then replay the timeline

```bash
make register-mysql2pg
make status
make verify                                  # the initial load must match before you replay
make replay FILE=<A1>/03_timeline.sql        # while Debezium is running
make verify
```

Then run the source owner's `04_views.sql` queries **on the target** (translate the
syntax where needed) and compare with the source: Q0 (integrity view) must return
zero rows on both; Q6 must give the three answers on both.

Measure **propagation delay**: insert one row with `tx_from = NOW(6)` on the source
and poll the target until it appears; or compare `source.ts_ms` in an event with the
wall clock when `make verify` first matches. Report the number in milliseconds.

**Evidence:** `make verify` before and after the replay; Q0 and Q6 on both engines; the delay.

## Step 5 — Break it on purpose (game day)

Run at least three of these and write expectation → observation → explanation:

1. **Target down.** `docker compose stop postgres`; replay a few more transactions; `docker compose start postgres`. Expectation: the sink task fails or retries, then catches up with no loss. Measure the catch-up time.
2. **Connect down.** `docker compose stop connect`; replay; `start`. Expectation: the source connector resumes from its stored binlog offset. Show the offset topic: `scripts/consume.sh a1_connect_offsets`.
3. **Schema change.** `ALTER TABLE … ADD COLUMN note VARCHAR(100)` on the source, then insert a row. Expectation: with `schema.evolution=basic` the sink adds the column. What happens with a `DROP COLUMN`?
4. **A delete.** Assignment 1 forbids deletes, so this is the E8 retraction done wrong on purpose: `DELETE` one version on the source. Expectation: the row disappears on the target (`delete.enabled=true`). Discuss why a system of record with transaction time should never emit this event.
5. **A write that violates a target CHECK.** Insert on the source a row that passes MySQL but fails a stricter PostgreSQL `CHECK` you added. Expectation: the sink task fails with the constraint error; the pipeline stops. Fix it and resume (`scripts/status.sh`, then `curl -X POST …/tasks/0/restart`). This is why constraints on a replica are a design decision.
6. **Duplicate delivery.** Restart the sink while events are flowing. Expectation: at-least-once delivery, but `upsert` on the primary key makes it idempotent; counts still match.

**Evidence:** for each experiment, the commands, the timestamps and the relevant log lines.

## Step 6 — The change log as transaction time (recommended)

```bash
make register-changelog
```

This second sink writes every event, flattened, into `*_changelog` tables with
`cdc_op`, `cdc_source_ts_ms`, `cdc_ts_ms` and `__deleted`. Compare for one entity:

- the `tx_from`/`tx_to` you wrote in Assignment 1 (application-assigned transaction time, simulated clock), and
- `cdc_source_ts_ms` (the real commit time, assigned by MySQL).

Explain in two paragraphs how the change log relates to the bitemporal model of
course 2, and why the two timestamps differ in your replay.

**Evidence:** one entity's history from `ward_head_version_changelog` (or your table), with both timestamps.

## Step 7 — Reverse direction (if the source is PostgreSQL, or as a bonus)

Put the Assignment 1 scripts in `db/postgres/init/` targeting database `university`
(connect to it with `\c university` at the top of your file), run
`ALTER TABLE … REPLICA IDENTITY FULL` on tables without a primary key (there should
be none), then:

```bash
make register-pg2mysql
make status
scripts/consume.sh a1pg.public.<table>
```

The sink writes into MySQL database `target`. The same steps 3–6 apply with the
dialects swapped. Note the differences you meet: `pgoutput` and the replication slot
(`SELECT * FROM pg_replication_slots;`), the publication, and what happens to the
slot if the connector is deleted without dropping it (WAL grows — check
`pg_current_wal_lsn()`).

## Step 8 — Hand in

- A zip of your project folder named `a1-sync-<surname1>-<surname2>.zip`, with `db/*/init/` filled in (no data dumps larger than a few MB; the generator or scripts instead), the connector files as used, and `docs/REPORT_TEMPLATE.md` completed. Remove the Docker volumes before zipping (`make reset`); the zip must contain only text files.
- Authorship evidence: either keep a local Git history (`git init` in the folder on day one, commit per step with your real names, include the `.git` folder in the zip) or sign every row of the step log in the report. Git is optional; the step log is not.
- Live demonstration in the seminar: `make reset && make up && make register-mysql2pg && make replay FILE=… && make verify`, from scratch, in under ten minutes.

## Step 7b — Bonus B alternative: Debezium Server, no Kafka

Since Debezium 3.6 the JDBC sink also runs inside **Debezium Server**, a single
process with no Kafka or Connect. The configuration in `alt/debezium-server/` does the
same MySQL → PostgreSQL replication with offsets and schema history in files:

```bash
make reset
docker compose -f docker-compose.yml -f alt/debezium-server/docker-compose.server.yml \
   --profile server up -d mysql postgres debezium-server
docker compose logs -f debezium-server
```

Compare with the Kafka Connect version in the report: what you lose (the replayable
topic, multiple consumers, the offsets you can inspect) and what you gain (one
process, no broker). The Server JDBC sink is recent: if a property name is rejected,
check the 3.6 Server documentation and record the fix in "failed attempts".
