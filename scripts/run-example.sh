#!/bin/bash
# Run documentation examples and compare their output with expected.txt.
# Usage: scripts/run-example.sh <name>...
#        scripts/run-example.sh --all
set -euo pipefail

REPO_ROOT="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." >/dev/null 2>&1 && pwd )"

# --8<-- [start:image]
DEFAULT_AGENT_IMAGE=ghcr.io/telemetryforge/agent:26.12.3@sha256:e8dd9c96dae75e3fa2153f9dcf1b0ea73e22f280f56dab572a3d11b4327da3a1
# --8<-- [end:image]
export AGENT_IMAGE="${AGENT_IMAGE:-$DEFAULT_AGENT_IMAGE}"

if [[ $# -eq 0 ]]; then
    echo "Usage: $0 <name>... | --all" >&2
    exit 2
fi

if [[ "$1" == "--all" ]]; then
    set --
    for dir in "$REPO_ROOT"/examples/*/; do
        set -- "$@" "$(basename "$dir")"
    done
fi

# Examples write their input, output and logs here.
WORK_ROOT="$(mktemp -d)"
trap 'rm -rf "$WORK_ROOT"' EXIT
# The agent image runs as a non-root user, which must be able to read the files.
chmod 755 "$WORK_ROOT"

failed=0
for name in "$@"; do
    example="$REPO_ROOT/examples/$name"
    if [[ ! -f "$example/run.sh" || ! -f "$example/expected.txt" ]]; then
        echo "ERROR: $example needs run.sh and expected.txt" >&2
        failed=1
        continue
    fi

    echo "=== $name ($AGENT_IMAGE)"
    export WORK_DIR="$WORK_ROOT/$name"
    mkdir -p "$WORK_DIR"

    status=0
    (cd "$example" && bash ./run.sh) > "$WORK_DIR/actual.txt" || status=$?
    cat "$WORK_DIR/actual.txt"

    if [[ $status -eq 0 ]] && diff -u "$example/expected.txt" "$WORK_DIR/actual.txt"; then
        echo "PASS: $name"
    else
        echo "FAIL: $name (run.sh exit code $status)" >&2
        for log in "$WORK_DIR"/*.log; do
            [[ -f "$log" ]] && { echo "--- last lines of $(basename "$log")"; tail -n 30 "$log"; } >&2
        done
        failed=1
    fi
done
exit "$failed"
