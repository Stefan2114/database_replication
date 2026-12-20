# Troubleshooting

Problems in the order you will probably meet them. Each one is also a lesson: write the ones you hit into the "failed attempts" section of the report. `<sink>` stands for the connector name in `connectors/sink.json`.

## Any pair

**Connect is healthy, but registering a connector returns HTTP 500.** Read `docker compose logs connect`. Usual causes: a wrong host, port or password in the connector file, or DBMS1 has not finished its first start (it is loading your init scripts); wait and retry.

**The source connector is RUNNING, but there are no topics for your tables.** Topics are created on the first event of each table, so a table without rows has no topic yet. Check the database, schema or table include list of `source.json`, then `make topics`.

**The sink is RUNNING, but nothing arrives on DBMS2.** `topics.regex` does not match the topic names of your source connector. Compare it with `make topics`; PostgreSQL topics are named `a1.<schema>.<table>` (INSTRUCTIONS.md, step 3).

**Sink task FAILED: the record key is empty, or a primary key is required.** A source table has no primary key. Assignment 1 requires one: add it on DBMS1, run `make reset`, start again.

**Sink task FAILED: foreign key violation.** A foreign key exists on DBMS2. The sink applies each table from its own topic, so a child row can arrive before its parent. Drop the foreign keys on DBMS2 (step 3) and restart the task.

**Sink task FAILED: CHECK constraint violated.** DBMS2 is stricter than DBMS1, or the data really violates the rule. This is failure test 5: decide whether the replica should enforce the rule, fix DBMS2, restart the task.

**Timestamps differ by your time-zone offset.** The source type has no time zone; Debezium sends it as microseconds since the epoch. If the target column has a time zone, DBMS2 applies a session or server time zone. Use a type without time zone (`DATETIME(6)`, step 3).

**The verification reports DIFF on a decimal or floating-point column only.** Check the target type: same precision and scale for decimals; no single-precision type for doubles. `verify.py` rounds floating-point values to 9 decimals, so a persistent difference is a real type mismatch.

**The verification reports DIFF on latency_probe.** DBMS2 has the extra `arrived` column. Delete the rows on DBMS1 after the measurement (step 4); both sides then compare as empty.

**The verification cannot connect after you adapted it.** The host names in `verify.py` are the service names of `docker-compose.yml`; the drivers are installed by the `pip install` line of the verify service.

**Everything matched, then stopped updating.** Run `make status`: a task in FAILED state prints the first line of its error. Kafka Connect does not restart failed tasks by itself:

```bash
SINK=http://localhost:8083/connectors/<sink>
curl -X POST "$SINK/restart?includeTasks=true&onlyFailed=true"
```

**You want a clean slate.** `make reset` deletes all volumes: the databases, the Kafka topics and the connector offsets. Deleting only a connector does not delete its offsets; registering it again under the same name resumes where it stopped.

## Specific DBMSs

**MySQL as DBMS2: Public Key Retrieval is not allowed.** MySQL 8 authenticates with `caching_sha2_password`; without TLS the client must be allowed to fetch the server key. Set `allowPublicKeyRetrieval=true` in the MySQL JDBC URL of the sink. Keep it for the lab; in production use TLS instead.

**PostgreSQL as DBMS1: permission errors on the publication, or WAL that keeps growing.** The connector creates the publication only if its user may (table owner or enough privileges); otherwise create the publication yourself as the owner. A deleted connector leaves its replication slot behind, and the slot keeps WAL: `SELECT pg_drop_replication_slot('<slot>');`.
