# Grading

Core 8 points + up to 2 bonus points = maximum 10. Both students receive the same
core mark unless the step log (and the commit history, if kept) and the demonstration show a
clear imbalance; then the marks are split accordingly.

| Part | Criterion | Points |
| --- | --- | --- |
| Environment and source (steps 0–2) | pipeline runs from `make reset`; source CDC configuration understood and explained (privileges, binlog) | 1.5 |
| Schema translation (step 3) | every type mapped and justified; FK ordering handled; differences from generated DDL noted if done | 1.5 |
| Snapshot, replay, verification (step 4) | `make verify` matches after snapshot and after replay; Q0 and Q6 agree on both engines; propagation delay measured | 2.0 |
| Game day (step 5) | at least three experiments with expectation, observation, explanation | 1.5 |
| Report and demonstration | step log complete, failed attempts documented, 10-minute demo from scratch, each student answers one question on the other's part | 1.5 |
| **Bonus A** | change-log sink (step 6) with the two-timestamp analysis | +1.0 |
| **Bonus B** | reverse direction (step 7) working, with the differences documented; or the same pipeline on Debezium Server (no Kafka) | +1.0 |

Deductions:
- the pipeline does not start from `make reset && make up` at the demo: fix live or lose the environment points;
- data dumps in the archive instead of scripts, or Docker volumes zipped in: −0.5;
- a sink that silently drops rows (counts differ, not noticed): −1.0 — noticing and explaining it is worth full marks.

Due: see the Teams announcement. Teams of two; the plan in `docs/WORKPLAN.md` is binding.
