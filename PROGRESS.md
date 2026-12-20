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

### 2026-12-20 — Step 0: ran the demo, pipeline works end to end
- Did: ran the full demo from a clean state — `make up`, `make register-mysql2pg`, `make status`, `make topics`, `make replay`, `make three-answers`, `make verify`, and inspected change events with `scripts/consume.sh`.
- Worked: both connectors and tasks RUNNING; the three `a1.university.*` topics present; three answers Rusu/Pop/Rusu on both engines; `make verify` reported ALL TABLES MATCH; change events show `op=r` (snapshot) and `op=u`/`op=c` (replay).
- Failed: two helper fixes needed to run on this machine — `scripts/status.sh` raised a Python 3.12+ f-string SyntaxError (bound the dict values to plain variables); the `verify` service command in `docker-compose.yml` failed in the container shell as a folded YAML string (switched it to an exec-form `sh -c` list).
- Evidence: `make status` output; `make verify` ALL TABLES MATCH; one full `ward_head_version` change event.


---

## Student 2 — target owner (DBMS2: MySQL)

Owns: the DBMS2 service; the schema translation; `connectors/sink.json`; `scripts/verify.py`; the measurements. Step 3, and the verification/measurement side of 4; failure tests 4 to 6.

<!-- newest entry on top -->
