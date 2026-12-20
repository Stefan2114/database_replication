# Assignment 1 → CDC: replicate your bitemporal database to another engine with Debezium

**Advanced Database Chapters and Cloud Databases · Master's programme 2026/27 · pair project**

You built a bitemporal database in Assignment 1. In this project, Student 1's Assignment 1
stays the *system of record* in its own DBMS, DBMS1 (source), and you replicate it live to a
database of a **different engine**, DBMS2 (target), using change data capture: a Debezium
source connector reads the change log of DBMS1, publishes every committed change to Kafka,
and the Debezium JDBC sink connector applies the changes to DBMS2.

The project folder contains a working demo for one pair, **MySQL 8.4 → PostgreSQL 17**, with
Debezium 3.6 on Kafka Connect. Run it first (step 0), then adapt it to your own pair: DBMS1 is
the DBMS Student 1 chose for Assignment 1; DBMS2 is a different DBMS (`docs/WORKPLAN.md`
explains how to choose it). Kafka and Kafka Connect stay the same for every pair.

Everything runs locally with Docker Compose. No cloud account is needed.

## What is in the box

The demo content on the left; what each pair adapts on the right.

| Path | Demo content | What you adapt for your pair |
| --- | --- | --- |
| `docker-compose.yml` | MySQL 8.4 (source), PostgreSQL 17 (target), Kafka (KRaft, single node), Debezium Connect 3.6 (MySQL, PostgreSQL and JDBC-sink connectors built in); a verify tool | the DBMS1 and DBMS2 services; Kafka and Connect stay unchanged |
| `db/mysql/init/` | MySQL users for Debezium and the app; smoke-test schema | the init scripts of DBMS1: CDC user, Student 1's `01_schema.sql` and `02_data.sql` |
| `db/postgres/init/` | target database, Debezium role, smoke-test schema | the init scripts of DBMS2: Student 2's translated target DDL |
| `connectors/mysql-source.json`, `connectors/postgres-sink.json` | the demo source and sink | — |
| `connectors/postgres-source.json`, `connectors/mysql-sink.json` | the PostgreSQL→MySQL pair | your `connectors/source.json` and `connectors/sink.json` |
| `scripts/` | register / status / topics / consume / replay / verify | `replay.sh` and `verify.py` carry the DBMS commands; adapt them to PostgreSQL and MySQL |
| `examples/ward_head/` | a smoke-test schema, a replayable timeline and the "three answers" check | nothing; used only by the demo |
| `docs/INSTRUCTIONS.md` | the step-by-step procedure (read this first) | — |
| `docs/WORKPLAN.md` | how the pair splits the work, and how the project is graded | — |
| `docs/REPORT_TEMPLATE.md` | the report you hand in: steps, who did what, evidence | — |
| `docs/TROUBLESHOOTING.md` | the problems everyone hits, and what they mean | — |

## Images used (all official, pinned)

| Image | Why this one |
| --- | --- |
| `mysql:8.4` | MySQL LTS; binlog in ROW format is the default |
| `postgres:17` | current PostgreSQL major |
| `quay.io/debezium/kafka:3.6` | Kafka in KRaft mode, packaged by the Debezium project |
| `quay.io/debezium/connect:3.6` | Kafka Connect with Debezium source connectors **and the Debezium JDBC sink** pre-installed |
| `python:3.12-slim` | runs `scripts/verify.py` |

Debezium 3.6 is the current stable series (July 2026). Check the [Debezium releases page](https://debezium.io/releases/) if you want a newer tag; keep both Debezium images on the same version.

## Prerequisites

Docker Engine 24+ (or Docker Desktop) with the Compose plugin, `make`, `curl`, `python3` (used by the helper scripts), about 6 GB of free RAM for the demo. On Windows, work inside WSL 2.

## Quick start (smoke test, 10 minutes)

```bash
make up                         # starts everything; waits for Kafka Connect
make register-mysql2pg          # MySQL source + PostgreSQL sink
make status                     # both RUNNING
make replay                     # replays examples/ward_head/timeline.sql into MySQL
make three-answers              # Rusu / Pop / Rusu — on both engines
make verify                     # counts and row hashes per table
```

Then follow `docs/INSTRUCTIONS.md` from step 1, where you move from the demo to your own
DBMS1 and DBMS2 and run the real experiments.

## The one idea behind the project

The sink never receives your tables. It receives **change events**: what a row
looked like before and after each committed transaction, and when it was committed.
That stream is transaction time made explicit (course 2), it is how copies stay
consistent without dual writes (course 3), and it is the same mechanism as DynamoDB
Streams and MongoDB change streams (courses 5 and 6). Your Assignment 1 timeline,
replayed while Debezium is capturing, becomes a sequence of such events, and DBMS2 must
end up giving the **same answers** as DBMS1, including the bitemporal point query (Q6)
of Assignment 1.
