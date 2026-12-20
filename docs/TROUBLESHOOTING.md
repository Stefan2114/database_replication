# Troubleshooting

Problems in the order you will probably meet them. Each one is also a lesson;
write the ones you hit into the report's "failed attempts".

**Connect is `healthy` but `make register-mysql2pg` returns 500.**
Read `docker compose logs connect`. Usual causes: wrong password, MySQL not
finished initialising (first start loads your scripts; wait), or a `database.server.id`
clash if you run two source connectors against the same MySQL — give each a unique id.

**Source connector RUNNING, no `a1.university.*` topics.**
`database.include.list` must match the database name exactly; the smoke-test tables
live in `university`. Topics are created on the first event; if there is no data in a
table, there is no topic yet.

**`Public Key Retrieval is not allowed`.**
MySQL 8 `caching_sha2_password` over a non-TLS connection. The configs set
`driver.allowPublicKeyRetrieval=true` (source) and `allowPublicKeyRetrieval=true` in
the JDBC URL (MySQL sink). Keep them for the lab; in production use TLS instead.

**Sink task FAILED: `… requires a primary key but record key is empty`.**
A table without a primary key. Assignment 1 requires one; add it on the source and
re-snapshot (`scripts/delete.sh` both connectors, `make reset`, start again).

**Sink task FAILED: foreign key violation during the snapshot.**
The sink wrote a child row before its parent (tables are independent streams). Create
FKs on the target after the snapshot, or restart the task once the parents are in:
`curl -X POST localhost:8083/connectors/sink-postgres-target/tasks/0/restart`.

**Sink task FAILED: `CHECK constraint … violated`.**
Your PostgreSQL translation is stricter than the MySQL source, or the data really
violates it. This is the experiment 5 of the game day: decide whether the replica
should enforce it, fix, restart the task.

**Timestamps are off by your time-zone offset.**
`DATETIME` has no zone; Debezium sends it as microseconds since epoch and the sink
writes `TIMESTAMP` (without time zone). If you declared `TIMESTAMPTZ` on the target,
PostgreSQL interprets the value in the session zone. Use `TIMESTAMP(6)`, as in the example.

**`make verify` reports DIFF on a DECIMAL or DOUBLE column only.**
Check `decimal.handling.mode` (precise keeps scale) and the target type
(`NUMERIC(p,s)`, not `REAL`). `verify.py` rounds floats to 9 decimals; a persistent
difference is a real type mismatch.

**Everything matched, then stopped updating.**
`scripts/status.sh`: a task in FAILED state shows the first line of the trace.
Connect does not restart failed tasks on its own.

**Kafka disk fills up / you want a clean slate.**
`make reset` deletes all volumes, including Kafka topics and connector offsets.
Deleting only a connector does **not** delete its offsets; re-registering with the
same name resumes where it stopped. That is a feature.

**PostgreSQL as source: `replication slot … is active` or WAL keeps growing.**
A deleted connector leaves its slot behind: `SELECT pg_drop_replication_slot('a1_slot');`.
Never delete the connector without dropping the slot on a real server.
