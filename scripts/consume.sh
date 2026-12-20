#!/usr/bin/env bash
# Print the change events of one topic from the beginning.
# Usage: scripts/consume.sh a1.university.ward_head_version
set -euo pipefail
TOPIC="${1:?topic}"
docker compose exec kafka /kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server kafka:9092 --topic "$TOPIC" --from-beginning \
  --property print.key=true --property key.separator=' => ' ${MAX_MESSAGES:+--max-messages $MAX_MESSAGES}
