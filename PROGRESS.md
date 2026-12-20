# Development progress log

Running record of the development work, kept as we go. This feeds the report: the failures feed section 7 (failed attempts) and the entries feed section 8 (step log).

**What to log:** every development action that changes a result (a service, a schema, a connector, a script, a test run). For each one record what you did, what worked, and what failed, with the error and what you changed to fix it. "Everything worked the first time" is not a credible answer in the report, so write the dead ends down when they happen, not at the end.

**What not to log:** documentation edits (this file, `docs/`, `README.md`). Changing docs is not a development action that influences the result.

**Convention:** newest entry at the top of each student's section. One entry per sitting or per step. Keep the entry short; paste long command output or logs into the report, not here.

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

<!-- newest entry on top -->


---

## Student 2 — target owner (DBMS2: MySQL)

Owns: the DBMS2 service; the schema translation; `connectors/sink.json`; `scripts/verify.py`; the measurements. Step 3, and the verification/measurement side of 4; failure tests 4 to 6.

<!-- newest entry on top -->
