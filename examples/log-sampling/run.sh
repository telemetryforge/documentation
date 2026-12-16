#!/bin/bash
# Called by scripts/run-example.sh, which sets AGENT_IMAGE and WORK_DIR.
set -euo pipefail

# One minute of logs: one request per second, and 200 errors during seconds 20 and 21.
# Windows follow record timestamps and the first one opens when the agent starts, so
# start on a later minute to get the same counts on every run.
start=$(( ($(date +%s) / 60 + 2) * 60 ))
awk -v start="$start" 'BEGIN {
    for (s = 0; s < 60; s++) {
        printf "{\"time\":\"%d\",\"level\":\"info\",\"message\":\"request completed\"}\n", start + s
        if (s == 20 || s == 21)
            for (i = 0; i < 100; i++)
                printf "{\"time\":\"%d\",\"level\":\"error\",\"message\":\"upstream timeout\"}\n", start + s
    }
}' > "$WORK_DIR/app.jsonl"

docker run --rm \
    -v "$PWD/fluent-bit.yaml:/example/fluent-bit.yaml:ro" \
    -v "$WORK_DIR:/work:ro" \
    "$AGENT_IMAGE" -c /example/fluent-bit.yaml \
    > "$WORK_DIR/sampled.jsonl" 2> "$WORK_DIR/agent.log"

count() { grep -c "$1" "$WORK_DIR/$2" || true; }

printf '%-8s %7s %7s\n' level before after
for level in info error; do
    printf '%-8s %7d %7d\n' "$level" \
        "$(count "\"level\":\"$level\"" app.jsonl)" \
        "$(count "\"level\":\"$level\"" sampled.jsonl)"
done
printf '%-8s %7d %7d\n' total "$(count '"level"' app.jsonl)" "$(count '"level"' sampled.jsonl)"
