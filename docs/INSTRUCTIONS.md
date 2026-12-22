# Instructions

Work through the steps in order. Each step ends with the evidence you put into your report (REPORT_TEMPLATE.md). Run every command from the project folder.

DBMS1 is the source: PostgreSQL, the DBMS of Student 1's Assignment 1, owned by Student 1. DBMS2 is the target: MySQL, owned by Student 2.

Kafka, Kafka Connect and the helper scripts `register.sh`, `status.sh`, `topics.sh` and `consume.sh` are the same for every pair.

## Step 0: run the demo (both students, together)

```bash
make up
make register-mysql2pg
make status
make topics
make replay
make three-answers
make verify
```

Expected: both connectors and their tasks RUNNING; the topics `a1.university.ward`, `a1.university.ward_head_version` and `a1.university.tx_registry`, besides the internal Connect topics; the three answers Rusu, Pop, Rusu on both engines; ALL TABLES MATCH.

Look at three change events:

```bash
MAX_MESSAGES=3 scripts/consume.sh a1.university.ward_head_version
```

In the payload of each event find `before`, `after`, `op` and `source.ts_ms`. Events with `op = r` come from the initial snapshot; `c` and `u` come from the replay.

**Evidence:** the output of `make status`, one complete event, the output of `make verify`.

## Step 1: DBMS1 service, schema and initial load (Student 1)

**The DBMS1 service.** DBMS1 is PostgreSQL. Define a `postgres` service in `docker-compose.yml` with the official image on a pinned version tag, a health check, a data volume, an init folder `db/postgres/init/`, and the CDC settings listed in step 2 (`wal_level=logical`). Kafka and Connect stay unchanged.

**Init scripts.** The PostgreSQL image runs the scripts in `/docker-entrypoint-initdb.d` once, in alphabetical order, on the first start of an empty volume. After any change to the init scripts run `make reset` before `make up`.

**Schema and initial load.** Copy Student 1's Assignment 1 files into the init folder:

```bash
make reset
cp <A1>/01_schema.sql   db/postgres/init/10_schema.sql
cp <A1>/02_data.sql     db/postgres/init/11_data.sql
mkdir -p timeline && cp <A1>/03_timeline.sql timeline/03_timeline.sql
```

The scripts must select the source schema themselves (`SET search_path` in PostgreSQL) and must not create or drop the database. Create the CDC user of step 2 in an init script as well.

The timeline stays outside the init folder: it is replayed in step 4, while Debezium is capturing, so that every event becomes a change record.

Check before starting:

- every table has a primary key: the sink uses it for upserts and deletes (Assignment 1 requires one);
- the transaction-time columns use a type without time zone and with microsecond precision, as required in Assignment 1 (PostgreSQL `TIMESTAMP(6)`).

```bash
make up
docker compose exec postgres psql -U postgres -d university -c '\dt'
```

Then count the rows of every table with `SELECT COUNT(*) FROM <table>;`.

**Evidence:** the DBMS1 service definition, the init mechanism you used, the list of tables and the row count of every table after the initial load.

## Step 2: make DBMS1 CDC-ready and write the source connector (Student 1)

PostgreSQL CDC prerequisites and user:

| CDC prerequisites | CDC user | Connector |
| --- | --- | --- |
| `wal_level=logical`; enough `max_replication_slots` and `max_wal_senders` | a role with LOGIN REPLICATION and SELECT on the tables; a publication, created by the connector or by the table owner | PostgresConnector, with `plugin.name=pgoutput` |

The full connector class is `io.debezium.connector.postgresql.PostgresConnector`.

Check the prerequisites with queries on DBMS1:

```bash
docker compose exec postgres psql -U postgres -d university -c "SHOW wal_level;"
docker compose exec postgres psql -U postgres -d university -c "SHOW max_replication_slots; SHOW max_wal_senders;"
docker compose exec postgres psql -U postgres -d university -c "\du"
```

Then write `connectors/source.json`, starting from `connectors/postgres-source.json`. Set the connector class, host, port, user, password, the schema to capture, `plugin.name=pgoutput`, and keep `topic.prefix = a1`. Keep the time-precision and decimal settings; check the Debezium 3.6 documentation of the PostgreSQL connector for every property you change.

**Evidence:** the prerequisites and the output of the queries that check them; the grants of the CDC user and why each privilege is needed; the connector class and every property you changed in `source.json`.

## Step 3: DBMS2 service, translated schema and sink connector (Student 2)

**The DBMS2 service.** DBMS2 is MySQL. Define a `mysql` service in `docker-compose.yml` with the official image on a pinned version tag, a health check, a data volume, an init folder `db/mysql/init/`, a target database and the user the sink connects with.

**The translated schema.** Write `db/mysql/init/10_target_schema.sql`: the same tables in the MySQL dialect, without data. Apply these rules and record every type decision in the report:

- keys: the value comes from the source; never generate it on the target (no AUTO_INCREMENT);
- timestamps: a type without time zone, with microsecond precision (MySQL `DATETIME(6)`); Debezium sends them as microseconds since the epoch;
- decimals: the same precision and scale (`decimal.handling.mode=precise`);
- enumerations and booleans: look at the events of step 0 or of your own snapshot before choosing the target type;
- CHECK constraints: keep them; a violation stops the sink (failure test 5);
- indexes: separate `CREATE INDEX` statements where MySQL requires it.

Mapping from PostgreSQL (source) to MySQL (target):

| PostgreSQL 17 | MySQL 8 | Note |
| --- | --- | --- |
| BIGINT GENERATED ALWAYS AS IDENTITY | BIGINT | no generated value on the target |
| TIMESTAMP(6) | DATETIME(6) | without time zone |
| DATE | DATE | sent as days since the epoch |
| NUMERIC(p,s) | DECIMAL(p,s) | same precision and scale |
| TEXT with a CHECK on the allowed values | VARCHAR with a CHECK on the allowed values | sent as the string value |
| BOOLEAN | TINYINT(1) or BOOLEAN | decided after looking at the events |
| CREATE INDEX | a separate CREATE INDEX | |
| FOREIGN KEY | none | see below |

**No foreign keys on the target.** The sink applies each table from its own Kafka topic, so a child row can reach DBMS2 before its parent, during the snapshot and during streaming, even when DBMS1 wrote both in one transaction. A foreign key on the replica would stop the pipeline. Referential integrity is enforced on DBMS1 and verified on DBMS2 with an orphan check in step 4. Explain this decision in the report.

**The sink connector.** Write `connectors/sink.json`, starting from `connectors/mysql-sink.json`. Keep `insert.mode=upsert`, `primary.key.mode=record_key`, `delete.enabled=true` and `schema.evolution=basic`. Set the JDBC URL, user and password, and make `topics.regex` and the route transform match the topic names of your source connector (check them with `make topics` after step 4 registers the source).

PostgreSQL source topic names: `a1.<schema>.<table>`.

MySQL sink JDBC URL (adapt host, port and database): `jdbc:mysql://mysql:3306/target`.

Check that the Connect image contains the MySQL JDBC driver, and add it if it does not.

**The latency probe.** Add to `10_target_schema.sql` the table used in step 4. Its `arrived` column defaults to the UTC clock of MySQL (`UTC_TIMESTAMP(6)`):

```sql
CREATE TABLE latency_probe (
    id      INT          PRIMARY KEY,
    sent    DATETIME(6) NOT NULL,
    arrived DATETIME(6) NOT NULL DEFAULT (UTC_TIMESTAMP(6))
);
```

Then start from a clean state, with Student 1's files from steps 1 and 2 in place, and list the tables of DBMS2:

```bash
make reset && make up
docker compose exec mysql mysql -uapp -papp target -e "SHOW TABLES;"
```

**Evidence:** the DBMS2 service definition; the mapping table completed for every type in your schema; the foreign-key decision; the JDBC URL, `topics.regex`, route and every other property you changed in `sink.json`; the list of tables on DBMS2.

## Step 4: snapshot, replay and verification (Student 1 replays; Student 2 verifies and measures)

Register both connectors and verify the snapshot.

```bash
scripts/register.sh connectors/source.json
scripts/register.sh connectors/sink.json
make status
make topics
make verify                                        # must match before the replay
```

`make verify` runs `scripts/verify.py`. Student 2 adapts it to the pair: the two connections and their Python drivers (`psycopg` for PostgreSQL, `mysql-connector-python` for MySQL), the query that finds primary keys, the normalisation of values in `norm()`, and the `pip install` line of the verify service in `docker-compose.yml`.

Replay the timeline into DBMS1 (Student 1), while both connectors run. Use `psql` inside the PostgreSQL container and run the whole file in one session, because the simulated clock of Assignment 1 is a session variable:

```bash
make replay FILE=timeline/03_timeline.sql
make verify
```

Compare the answers (Student 2), on DBMS1 and on DBMS2, translating the syntax where needed:

- Q0, the integrity view from Student 1's `04_views.sql`: zero rows on both;
- Q6, the bitemporal point query: the same three answers on both;
- the orphan check on DBMS2: for every foreign key of DBMS1, a query that returns child rows without a parent; zero rows expected.

**Propagation delay (Student 2).** Create a `latency_probe (id, sent)` table on DBMS1 and insert one row per second for 20 seconds, with `sent` set by the UTC clock of DBMS1:

```bash
docker compose exec -T postgres psql -U postgres -d football -c \
  "CREATE TABLE latency_probe (id INT PRIMARY KEY, sent TIMESTAMP(6) NOT NULL);"
for i in $(seq 1 20); do
  docker compose exec -T postgres psql -U postgres -d football -c \
     "INSERT INTO latency_probe VALUES ($i, (clock_timestamp() AT TIME ZONE 'UTC'));"
  sleep 1
done
```

On DBMS2, compute the number of rows, the median and the maximum of `arrived - sent` in milliseconds:

```bash
docker compose exec mysql mysql -uapp -papp target -e "
  WITH delays AS (
    SELECT TIMESTAMPDIFF(MICROSECOND, sent, arrived) / 1000.0 AS delay_ms
    FROM latency_probe
  ), ranked AS (
    SELECT delay_ms,
           ROW_NUMBER() OVER (ORDER BY delay_ms) AS row_num,
           COUNT(*) OVER () AS row_count
    FROM delays
  )
  SELECT MAX(row_count) AS n,
         AVG(CASE WHEN row_num IN (FLOOR((row_count + 1) / 2), FLOOR((row_count + 2) / 2))
                  THEN delay_ms END) AS median_ms,
         MAX(delay_ms) AS max_ms
  FROM ranked;"
```

Then delete the rows of the probe table on DBMS1. The deletes propagate, both tables end up empty, and the verification matches again despite the extra `arrived` column:

```bash
docker compose exec -T postgres psql -U postgres -d football -c "DELETE FROM latency_probe;"
make verify
```

**Evidence:** the verification before and after the replay; the replay command you used; the changes to `verify.py`, if any; Q0, Q6 and the orphan check on both DBMSs; n, median and maximum delay in milliseconds.

## Step 5: failure testing (Student 1: tests 1 to 3; Student 2: tests 4 to 6)

Run all six tests. For each one, write the expectation before running it, then the observation, with timestamps and the relevant lines from `docker compose logs connect` and `make status`, then the explanation of any difference. `<sink>` stands for the name in `connectors/sink.json`.

### Student 1, source side

1. **Connect down.** `docker compose stop connect`; replay a few transactions on DBMS1; `docker compose start connect`. Expectation: the source connector resumes from its stored position in the DBMS1 change log and nothing is lost. Show the stored offset with `MAX_MESSAGES=5 scripts/consume.sh a1_connect_offsets`.
2. **Schema change.** On DBMS1, add a column to one table (`ALTER TABLE <table> ADD note VARCHAR(100)`), then insert a row with a note. Expectation: the sink adds the column on DBMS2 (`schema.evolution=basic`). Then drop the column on DBMS1 and explain why the verification now reports DIFF for that table; restore the match by dropping the column on DBMS2 by hand.
3. **A delete.** Assignment 1 forbids deletes; delete one version row on DBMS1 on purpose. Expectation: the row disappears from DBMS2. Explain why a database with transaction time should never emit this event, and which event a correct retraction emits instead (closing `tx_to` is an update).

### Student 2, target side

4. **Target down.** `docker compose stop mysql`; Student 1 replays a few more transactions; `docker compose start mysql`. Expectation: the sink task retries or fails; once restarted it catches up with no loss. Measure the catch-up time. Restart a failed task with:

   ```bash
   SINK=http://localhost:8083/connectors/<sink>
   curl -X POST "$SINK/restart?includeTasks=true&onlyFailed=true"
   ```

5. **A row that violates a target CHECK.** Add on DBMS2 a CHECK stricter than the source's, for example `CHECK (valid_from >= DATE '2026-01-01')`; insert on DBMS1 a row that DBMS1 accepts and DBMS2 rejects. Expectation: the sink task fails with the constraint error and the pipeline stops for all tables. Fix the target, restart the task, verify again. Explain why constraints on a replica are a design decision.
6. **Duplicate delivery.** Restart the sink while Student 1 replays transactions. Expectation: Kafka Connect delivers at least once, so some events may be applied twice; upserts on the primary key make that idempotent, and the verification still matches.

   ```bash
   SINK=http://localhost:8083/connectors/<sink>
   curl -X POST "$SINK/restart?includeTasks=true"
   ```

**Evidence:** for each test, the commands, the timestamps, the relevant log lines and the explanation.

## Step 6: upload and recording (both students)

**Upload.** In the Teams shared folder, open the Project folder and create a folder named `surname1_surname2`, with Student 1's surname first (for example `Popescu_Ionescu`). Upload into it the project files themselves, unarchived (no zip, no tar):

- `docker-compose.yml`, the `Makefile` and `scripts/`, as you adapted them;
- `db/postgres/init/` and `db/mysql/init/`;
- `connectors/source.json` and `connectors/sink.json`;
- `timeline/03_timeline.sql`;
- `REPORT.pdf`, written following REPORT_TEMPLATE.md, with the step log initialled by both students;
- the recording, `surname1_surname2_demo.mp4`.

Run `make reset` before uploading, and upload no Docker volumes and no data dumps.

**Recording.** A screen recording with sound, at most ten minutes, made after the last change to the uploaded files, in which both students speak. Any recorder that produces MP4 is fine. It shows, from a clean state:

```bash
make reset && make up
scripts/register.sh connectors/source.json
scripts/register.sh connectors/sink.json
make status
<replay of timeline/03_timeline.sql into DBMS1>
make verify
<Q6 on DBMS1, then on DBMS2>
```

Student 1 narrates the DBMS1 side and Student 2 the DBMS2 side. Then each student explains one decision from the other student's part: Student 1 explains one type mapping or the foreign-key decision; Student 2 explains one CDC prerequisite of DBMS1 or one property of `source.json`.
