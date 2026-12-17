#!/bin/bash
# Called by scripts/run-example.sh, which sets AGENT_IMAGE and WORK_DIR.
set -euo pipefail

name="check-configuration-$$"
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT

check() { # check <configuration file>
    local status=0
    docker run --rm -v "$PWD:/example:ro" "$AGENT_IMAGE" \
        -c "/example/$1" --dry-run > "$WORK_DIR/${1%.yaml}.log" 2>&1 || status=$?
    echo "== $1: exit code $status"
    # Leave out the time, which is different on every run.
    sed -n 's/^\[[0-9/: .]*\] \[error\]/[error]/p; /configuration test is successful/p' "$WORK_DIR/${1%.yaml}.log"
}

check fluent-bit.yaml
check misspelt-plugin.yaml
check missing-parser.yaml

echo "== missing-parser.yaml: started"
docker run -d --name "$name" -v "$PWD:/example:ro" "$AGENT_IMAGE" \
    -c /example/missing-parser.yaml > /dev/null
for _ in $(seq 30); do
    docker logs "$name" > "$WORK_DIR/started.log" 2>&1
    grep -q 'worker #0 started' "$WORK_DIR/started.log" && break
    sleep 1
done
sed -n 's/^\[[0-9/: .]*\] \[error\]/[error]/p' "$WORK_DIR/started.log"
docker inspect -f 'agent state: {{.State.Status}}' "$name"
