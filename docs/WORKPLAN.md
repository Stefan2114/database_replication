# Work plan and grading

The project is done in pairs, with one fixed split of the work. Student 1 is the source owner (DBMS1, PostgreSQL, the Assignment 1 database that is replicated); Student 2 is the target owner (DBMS2, MySQL). Both students must be able to run the whole pipeline from scratch, and both appear in the recording.

## Who does what

The steps are defined in INSTRUCTIONS.md; this is the split.

| | Student 1: source owner, DBMS1 | Student 2: target owner, DBMS2 |
| --- | --- | --- |
| Owns | the DBMS1 service and its CDC configuration; the Assignment 1 database (schema, initial load, timeline); `connectors/source.json`; the replay command | the DBMS2 service; the schema translation; `connectors/sink.json`; `scripts/verify.py`; the measurements |
| Steps | 1, 2, and the source side of 4 | 3, and the verification/measurement side of 4 |
| Failure testing (step 5) | 1 Connect down; 2 schema change; 3 a delete | 4 target down; 5 CHECK violation; 6 duplicate delivery |
| Recording (step 6) | narrates the DBMS1 side; explains one decision from Student 2's part | narrates the DBMS2 side; explains one decision from Student 1's part |
| Typical traps | logical WAL not enabled; privileges of the CDC user; init scripts that create the database or depend on file order; a timeline that needs one session | timestamps mapped to a type with time zone; generated keys on the target; foreign keys on the target; topic names not matched by `topics.regex`; a failed sink task stopping all tables |

Steps 0 (the demo) and 6 (upload and recording) are done together. In the report, sections 1, 7 and 8 and the shared rows of section 2 are written together; REPORT_TEMPLATE.md marks who owns each remaining row.

## Grading

Maximum 8 points. Both students receive the same mark unless the step log and the recording show a clear imbalance; then the mark is split according to the step log. If the step log shows one student doing more than 65% of the work, the marks are split accordingly.

| Part | Steps | Criterion | Points |
| --- | --- | --- | --- |
| Environment and source | 0 to 2 | the DBMS1 service, its CDC prerequisites and the source connector work from a clean state (`make reset`); the configuration is explained (settings, privileges) | 1.5 |
| Target and schema translation | 3 | the DBMS2 service and the sink connector work; every type mapped from DBMS1 to DBMS2 and justified; the foreign-key decision explained | 1.5 |
| Snapshot, replay, verification | 4 | the verification matches after the snapshot and after the replay; Q0, Q6 and the orphan check agree on DBMS1 and DBMS2; propagation delay measured | 2.0 |
| Failure testing | 5 | all six tests, each with expectation, observation and explanation | 1.5 |
| Report, upload and recording | 6 | step log complete and initialled; failed attempts documented; files uploaded unarchived in `Project/surname1_surname2`; recording from a clean state, at most ten minutes, both students speaking, each explaining one decision from the other's part | 1.5 |
| **Total** | | | **8.0** |

Deductions:

- The recording does not start from a clean state, or the pipeline fails in it: lose the 1.5 points for environment and source.
- Docker volumes, data dumps or archives in the uploaded folder instead of the files themselves: −0.5.
- A sink that silently drops rows (counts differ and the report does not notice): −1.0. Noticing and explaining a difference earns full marks for that check.

Due date: see the Teams announcement. The upload time in the Teams folder counts as the hand-in time.

## Rules

- The step log in the report is the record of who did what: one row per step, written the day the work is done, initialled by both students.
- Failed attempts are mandatory: what you tried, the error, what you changed.
- The evidence of each step goes into the report when the step is done, not at the end.
