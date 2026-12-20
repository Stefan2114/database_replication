# Splitting the work in a pair

Two ways to divide the project. Pick one and write it in the report (section 1).
Whatever the split, **both** students must be able to run the full pipeline from
scratch at the demonstration, and I will ask each of you one question about the
other's part.

## Option A — split by side (recommended)

| | Source owner | Target owner |
| --- | --- | --- |
| Owns | the Assignment 1 database that is replicated, the MySQL (or PostgreSQL) container, the binlog/WAL configuration, the **source connector** | the other engine, the **schema translation**, the **sink connector(s)**, the verification tooling |
| Steps in `INSTRUCTIONS.md` | 1, 2, 4 (replay), 7 if the source is PostgreSQL | 3, 4 (verify + queries on the target), 6 |
| Game day (step 5) | experiments 2 (Connect down) and 3 (schema change) | experiments 1 (target down) and 5 (CHECK violation); 4 and 6 together |
| Report sections | 2, 3, 5 | 4, 6, 7 |
| Typical traps to own | privileges, `database.server.id`, binlog retention, replay ordering | type mapping, FK ordering during snapshot, `record_key` without a PK, `quote.identifiers` |

Joint: step 0 (smoke test, together, first hour), the propagation-delay measurement, the discussion in step 6, the demonstration.

## Option B — split by phase

| Phase | Student 1 | Student 2 |
| --- | --- | --- |
| Week 1: environment and snapshot (steps 0–3) | leads; the other reviews and reproduces on their machine | reviews, reproduces, writes the translation table |
| Week 2: replay and verification (step 4) | writes the delay measurement | leads; the other reviews |
| Week 3: game day and change log (steps 5–6) | experiments 1, 3, 5 | experiments 2, 4, 6 and the change-log analysis |
| Report | sections 2, 4, 6 | sections 3, 5, 7; both write section 8 |

Option B keeps both students in every layer but needs more coordination; use it
if you both want to learn both sides and can meet twice a week.

## Rules that apply to both options

- Authorship: either a local Git history (`git init` in the unzipped folder, both as committers, small commits with real names — no remote needed) **or** a step log in the report where every row names who did it and is initialled by both. The step log is mandatory in both cases.
- Every step's evidence goes into the report the day it is done, not at the end.
- The "failed attempts" section is mandatory, as in Assignment 1: what you tried, why it did not work, what you changed.
- If the step log (or the commit log, if you keep one) shows one student doing more than 65% of the work and the report says 50/50, I will ask why.
