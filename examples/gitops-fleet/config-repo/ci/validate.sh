#!/bin/bash
# Check a configuration before it can reach an agent.
# Usage: ci/validate.sh [file]
set -euo pipefail

config="$(realpath "${1:-fluent-bit.yaml}")"
image="${AGENT_IMAGE:-ghcr.io/telemetryforge/agent:26.12.3}"
# Set every variable that the configuration refers to. Use test values.
run_args=(-e ENVIRONMENT=ci -v "$config:/config/fluent-bit.yaml:ro")

# 1. Can the file be read? This finds unknown plugins and options.
# Check the message: up to 26.12.3, a valid file that uses llm_tag or the list
# options of dedup exits with code 127.
output="$(docker run --rm "${run_args[@]}" "$image" -c /config/fluent-bit.yaml --dry-run 2>&1 || true)"
if ! grep -q 'configuration test is successful' <<< "$output"; then
    echo "$output" >&2
    echo "FAIL: the file cannot be read" >&2
    exit 1
fi

# 2. Do the plugins start? A plugin that cannot start stops the agent.
container="$(docker run -d "${run_args[@]}" "$image" -c /config/fluent-bit.yaml)"
trap 'docker rm -f "$container" > /dev/null' EXIT
sleep 5
if [[ "$(docker inspect -f '{{.State.Running}}' "$container")" != "true" ]]; then
    docker logs "$container" >&2
    echo "FAIL: the agent stopped" >&2
    exit 1
fi
echo "PASS: $(basename "$config")"
