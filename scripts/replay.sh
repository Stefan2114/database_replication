#!/usr/bin/env bash
# Replay a timeline file against the PostgreSQL source while Debezium is capturing.
# Usage: scripts/replay.sh path/to/03_timeline.sql
set -euo pipefail
FILE="${1:?usage: replay.sh <timeline.sql>}"
docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U postgres -d football -f - < "$FILE"
echo "replayed $FILE"
