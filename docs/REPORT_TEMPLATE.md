# Report template

Write the report in any editor, following this structure, and upload it as `REPORT.pdf` into your folder `Project/surname1_surname2` (INSTRUCTIONS.md, step 6). Paste the evidence as text (command output, log lines, query results) in monospaced blocks, not as screenshots, and name who produced each piece. Maximum 10 pages.

| Field | Value |
| --- | --- |
| Student 1 (source owner) | |
| Student 2 (target owner) | |
| DBMS1 (source): DBMS and version | |
| DBMS2 (target): DBMS and version | |
| Teams folder | `Project/surname1_surname2` |
| Recording: file name and length | `surname1_surname2_demo.mp4` |

## 1. Work split (together)

Confirm the split of WORKPLAN.md and list any deviation, with the reason.

## 2. Environment (steps 0 to 3)

| Item | Value | By |
| --- | --- | --- |
| Demo (step 0): `make status`, one complete change event, `make verify` | | together |
| Versions of DBMS1, DBMS2, Kafka, Debezium | | together |
| `docker-compose.yml`: the DBMS1 service and its CDC settings | | Student 1 |
| CDC prerequisites of DBMS1 and the queries that check them | | Student 1 |
| CDC user, its privileges, and why each is needed | | Student 1 |
| `connectors/source.json`: connector class and every property you changed | | Student 1 |
| `docker-compose.yml`: the DBMS2 service | | Student 2 |
| `connectors/sink.json`: JDBC URL, `topics.regex`, route, and every other property you changed | | Student 2 |

## 3. Source schema and initial load (step 1, Student 1)

The init mechanism used for DBMS1. The tables and their row counts after the initial load. Every change you made to the Assignment 1 scripts to run them here, with the reason.

## 4. Schema translation (step 3, Student 2)

The mapping table from DBMS1 to DBMS2 for every type in the schema. The foreign-key decision and its justification. The list of tables on DBMS2.

## 5. Snapshot, replay and verification (step 4)

| Check | DBMS1 | DBMS2 | Match | By |
| --- | --- | --- | --- | --- |
| Verification after the snapshot | | | | Student 2 |
| Replay command used | | | | Student 1 |
| Verification after the replay | | | | Student 2 |
| Changes made to `verify.py` | | | | Student 2 |
| Q0 integrity view | | | | Student 2 |
| Q6 three answers | | | | Student 2 |
| Orphan check | | | | Student 2 |
| Propagation delay: n, median ms, maximum ms | | | | Student 2 |

## 6. Failure testing (step 5)

| # | Test | Expected | Observed (timestamps, log lines) | Explanation | By |
| --- | --- | --- | --- | --- | --- |
| 1 | Connect down | | | | Student 1 |
| 2 | Schema change | | | | Student 1 |
| 3 | A delete | | | | Student 1 |
| 4 | Target down | | | | Student 2 |
| 5 | CHECK violation | | | | Student 2 |
| 6 | Duplicate delivery | | | | Student 2 |

## 7. Failed attempts (together)

What did not work, in order, with the error message and what you changed. This section is graded; "everything worked the first time" is not a credible answer.

## 8. Step log (together)

One row per step, written the day the work is done. This is the record used for grading.

| Date | Step | What was done | Who | Evidence (section) | Initials S1 | Initials S2 |
| --- | --- | --- | --- | --- | --- | --- |
| | 0 | demo | both | 2 | | |
| | 1 | | Student 1 | 2, 3 | | |
| | 2 | | Student 1 | 2 | | |
| | 3 | | Student 2 | 2, 4 | | |
| | 4 | | both | 5 | | |
| | 5.1 to 5.3 | | Student 1 | 6 | | |
| | 5.4 to 5.6 | | Student 2 | 6 | | |
| | 6 | upload and recording | both | | | |
