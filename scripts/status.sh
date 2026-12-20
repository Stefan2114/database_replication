#!/usr/bin/env bash
# Status of every connector and task; prints the first error trace if any.
set -euo pipefail
CONNECT="${CONNECT_URL:-http://localhost:8083}"
for c in $(curl -fsS "$CONNECT/connectors" | python3 -c "import json,sys; print(' '.join(json.load(sys.stdin)))"); do
  curl -fsS "$CONNECT/connectors/$c/status" | python3 -c '
import json,sys
s=json.load(sys.stdin)
name=s["name"]; cstate=s["connector"]["state"]
print(f"{name:32s} connector={cstate}", end="")
for t in s["tasks"]:
    tid=t["id"]; tstate=t["state"]
    print(f"  task{tid}={tstate}", end="")
    if tstate=="FAILED": print("\n    " + t.get("trace","").splitlines()[0])
print()'
done
