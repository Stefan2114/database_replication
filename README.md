# Assignment 1 → CDC: replicate your bitemporal database to another engine with Debezium

**Advanced Database Chapters and Cloud Databases · Master's programme 2026/27 · pair project**

You built a bitemporal database in Assignment 1. In this project you keep it as the
*system of record* and replicate it, live, to a database of a **different engine**
using change data capture. Default direction: **MySQL 8.4 → PostgreSQL 17** with
Debezium 3.6 on Kafka Connect. The reverse direction is also provided.

Everything runs locally with one `docker compose up`. No cloud account is needed.

## What is in the box

| Path | Purpose |
| --- | --- |
| `docker-compose.yml` | MySQL 8.4 (source), PostgreSQL 17 (target), Kafka (KRaft, single node), Debezium Connect 3.6 (with MySQL, PostgreSQL and JDBC-sink connectors built in); optional Adminer and a verify tool |
| `db/mysql/init/` | MySQL users for Debezium and the app; **where your `01_schema.sql` and `02_data.sql` go** |
| `db/postgres/init/` | target database and Debezium role; **where your translated target DDL goes** |
| `connectors/` | ready connector configurations: MySQL source, PostgreSQL sink, append-only change-log sink, and the reverse pair |
| `scripts/` | register / status / topics / consume / replay / verify |
| `examples/ward_head/` | a smoke-test schema, a replayable timeline and the "three answers" check |
| `docs/INSTRUCTIONS.md` | the step-by-step procedure (read this first) |
| `docs/WORKPLAN.md` | how to split the work in a pair, two options |
| `docs/REPORT_TEMPLATE.md` | the report you hand in: steps, who did what, evidence |
| `docs/GRADING.md` | how the project is graded (8 + 2 points) |
| `docs/TROUBLESHOOTING.md` | the problems everyone hits, and what they mean |

## Images used (all official, pinned)

| Image | Why this one |
| --- | --- |
| `mysql:8.4` | MySQL LTS; binlog in ROW format is the default |
| `postgres:17` | current PostgreSQL major |
| `quay.io/debezium/kafka:3.6` | Kafka in KRaft mode, packaged by the Debezium project |
| `quay.io/debezium/connect:3.6` | Kafka Connect with Debezium source connectors **and the Debezium JDBC sink** pre-installed |
| `adminer:5` (optional) | web client for both databases |
| `python:3.12-slim` (optional) | runs `scripts/verify.py` |

Debezium 3.6 is the current stable series (July 2026). Check the [Debezium releases page](https://debezium.io/releases/) if you want a newer tag; keep both Debezium images on the same version.

## Distribution and integrity

You receive this project as `a1-debezium-sync.zip` from Teams. Check it before unpacking:

```bash
sha256sum a1-debezium-sync.zip     # must match the hash posted with the zip
```

The zip contains only text files (compose, SQL, JSON, scripts, docs). The containers
themselves are pulled from the official registries listed below when you run `make up`.

## Prerequisites

Docker Engine 24+ (or Docker Desktop) with the Compose plugin, `make`, `curl`, `python3` (used by the helper scripts), about 6 GB of free RAM for the five containers.

## Quick start (smoke test, 10 minutes)

```bash
unzip a1-debezium-sync.zip && cd a1-debezium-sync
make up                         # starts everything; waits for Kafka Connect
make register-mysql2pg          # MySQL source + PostgreSQL sink
make status                     # both RUNNING
make replay                     # replays examples/ward_head/timeline.sql into MySQL
make three-answers              # Rusu / Pop / Rusu — on both engines
make verify                     # counts and row hashes per table
```

Then follow `docs/INSTRUCTIONS.md` to replace the smoke-test schema with one
student's Assignment 1 and run the real experiments.

## The one idea behind the project

The sink never receives your tables. It receives **change events**: what a row
looked like before and after each committed transaction, and when. That stream is
transaction time made explicit (course 2), it is how copies stay consistent without
dual writes (course 3), and it is the same mechanism as DynamoDB Streams and MongoDB
change streams (courses 5 and 6). Your Assignment 1 timeline, replayed while
Debezium is watching, becomes a sequence of such events, and the target must end
up giving the **same three answers** to the "who headed W1 on 2 March" question.
