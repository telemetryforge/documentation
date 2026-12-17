#!/bin/bash
# Called by scripts/run-example.sh, which sets AGENT_IMAGE and WORK_DIR.
set -euo pipefail

docker run --rm \
    -v "$PWD:/example:ro" \
    "$AGENT_IMAGE" -c /example/fluent-bit.yaml \
    > "$WORK_DIR/output.jsonl" 2> "$WORK_DIR/agent.log"

# Leave out the time, which is different on every run.
sed -n 's/^{"date":[0-9.]*,/{/p' "$WORK_DIR/output.jsonl"
grep -o "failed to convert\. key=.*" "$WORK_DIR/output.jsonl" "$WORK_DIR/agent.log" | cut -d: -f2-
