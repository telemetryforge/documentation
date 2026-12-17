#!/bin/bash
# Called by scripts/run-example.sh, which sets AGENT_IMAGE and WORK_DIR.
# Checks an upstream configuration with the agent, then keeps the unsupported
# filter in an upstream Fluent Bit that forwards to the agent.
set -euo pipefail

# --8<-- [start:upstream-image]
UPSTREAM_IMAGE=ghcr.io/fluent/fluent-bit:4.2.4@sha256:f0d24db349929c1b9fd655384278c687993070c3ba325490f130fae12aa9d60c
# --8<-- [end:upstream-image]

prefix="migrate-$$"
cleanup() {
    docker logs "$prefix-upstream" > "$WORK_DIR/upstream.log" 2>&1 || true
    docker rm -f "$prefix-upstream" "$prefix-agent" > /dev/null 2>&1 || true
    docker network rm "$prefix" > /dev/null 2>&1 || true
}
trap cleanup EXIT

echo "== Check the old configuration"
status=0
docker run --rm -v "$PWD:/example:ro" "$AGENT_IMAGE" \
    -c /example/old.yaml --dry-run > "$WORK_DIR/check.log" 2>&1 || status=$?
grep -o "\[config\] section .*" "$WORK_DIR/check.log"
echo "exit code $status"

echo "== Records received by the agent"
docker network create "$prefix" > /dev/null
docker run -d --name "$prefix-agent" --network "$prefix" --network-alias agent \
    -v "$PWD:/example:ro" "$AGENT_IMAGE" -c /example/agent.yaml > /dev/null
docker run -d --name "$prefix-upstream" --network "$prefix" \
    -v "$PWD:/example:ro" "$UPSTREAM_IMAGE" \
    /fluent-bit/bin/fluent-bit -c /example/upstream.yaml > /dev/null

for _ in $(seq 30); do
    docker logs "$prefix-agent" > "$WORK_DIR/agent.log" 2>&1
    [[ "$(grep -c '^{"date"' "$WORK_DIR/agent.log" || true)" -ge 3 ]] && break
    sleep 1
done
# Leave out the time, which is different on every run.
sed -n 's/^{"date":[0-9.]*,/{/p' "$WORK_DIR/agent.log"
