#!/usr/bin/env bash
# Status of every connector and task; prints the first error trace if any.
set -euo pipefail
CONNECT="${CONNECT_URL:-http://localhost:8083}"
for c in $(curl -fsS "$CONNECT/connectors" | python3 -c "import json,sys; print(' '.join(json.load(sys.stdin)))"); do
  curl -fsS "$CONNECT/connectors/$c/status" | python3 -c '
import json,sys
s=json.load(sys.stdin)
print(f"{s[\"name\"]:32s} connector={s[\"connector\"][\"state\"]}", end="")
for t in s["tasks"]:
    print(f"  task{t[\"id\"]}={t[\"state\"]}", end="")
    if t["state"]=="FAILED": print("\n    " + t.get("trace","").splitlines()[0])
print()'
done
