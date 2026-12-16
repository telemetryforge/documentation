#!/bin/bash
# Called by scripts/run-example.sh, which sets AGENT_IMAGE and WORK_DIR.
# Each scenario has its own Compose project, so that they can run at the same time.
# shellcheck disable=SC2317,SC2329 # Functions are called by name
set -euo pipefail

ROOT_DIR="$WORK_DIR"

# --- Helpers. They use the settings that run_scenario makes for one scenario.

compose() { docker compose "$@" 2>> "$ROOT_DIR/$name-compose.log"; }

# Write records first..last in one go. The optional third argument pads each record.
send() {
    seq -f "record %04g ${3:-}" "$1" "$2" >> "$WORK_DIR/app.log"
}

metrics() { curl -sf "http://$(compose port agent 2020)/$1" || true; }

# Records read since the agent last started
has_read() {
    metrics api/v2/metrics/prometheus |
        grep -qxF "fluentbit_input_records_total{name=\"tail.0\"} $1"
}

no_chunks() { metrics api/v1/storage | grep -q '"total_chunks":0,'; }

# Wait until every chunk was delivered or dropped. The agent updates this count
# every 5 seconds, so wait for a new count first.
wait_for_empty_buffer() {
    sleep 6
    wait_for no_chunks
}

is_stopped() { [[ -z "$(compose ps --quiet --status running "$1")" ]]; }

# SIGKILL: the agent has no time to flush or clean up. Compose does not start a
# container that it still sees as running, so wait until it has stopped.
kill_and_restart_agent() {
    compose kill agent
    wait_for is_stopped agent
    compose start agent
}

received() { compose cp "$1:/data/received.log" - | tar -xO 2> /dev/null | grep -o 'record [0-9]*'; }

has_received() { [[ "$(received backend | wc -l)" -ge "$1" ]]; }

wait_for() {
    local deadline=$(( SECONDS + 120 ))
    until "$@"; do
        if (( SECONDS > deadline )); then
            echo "$name: timed out waiting for: $*" >&2
            return 1
        fi
        sleep 0.5
    done
}

# Start the services and deliver the first records, then stop the backend.
start_then_stop_backend() {
    send 1 "$1" "${2:-}"
    compose up -d agent backend
    wait_for has_received "$1"
    compose stop backend
}

# Derive a scenario's configuration from fluent-bit.yaml
change_config() {
    sed "$1" fluent-bit.yaml > "$WORK_DIR/agent.yaml"
    if cmp -s fluent-bit.yaml "$WORK_DIR/agent.yaml"; then
        echo "$name: this changed nothing in fluent-bit.yaml: $1" >&2
        return 1
    fi
    export AGENT_CONFIG="$WORK_DIR/agent.yaml"
}

# --- Scenarios

# --8<-- [start:outage]
outage() {
    send 1 100
    compose up -d agent backend
    wait_for has_received 100

    compose stop backend
    send 101 200
    wait_for has_read 200

    kill_and_restart_agent
    send 201 300
    wait_for has_read 100

    compose start backend
    wait_for_empty_buffer
}
# --8<-- [end:outage]

memory_buffer() {
    change_config 's/storage.type: filesystem/storage.type: memory/'
    outage
}

retry_limit() {
    change_config '/retry_limit:/d'
    start_then_stop_backend 100
    send 101 200
    wait_for has_read 200
    wait_for_empty_buffer
    compose start backend
    send 201 300
    wait_for has_read 300
    wait_for_empty_buffer
}

# One 20 KB record in each chunk. A 100 KB buffer holds the last three.
full_buffer() {
    local i padding
    padding="$(printf 'x%.0s' {1..20000})"
    change_config 's/total_limit_size: 1G/total_limit_size: 100K/'
    start_then_stop_backend 1 "$padding"
    for i in {2..11}; do
        send "$i" "$i" "$padding"
        wait_for has_read "$i"
        sleep 2 # Longer than the flush interval, so that the next record starts a chunk
    done
    compose start backend
    wait_for_empty_buffer
}

rejected() {
    change_config 's/format: json/format: msgpack/' # The test backend answers 400 to this
    send 1 100
    compose up -d agent backend
    wait_for has_read 100
    wait_for_empty_buffer
}

# The backend has the request, but the agent stops before it sees the answer.
lost_answer() {
    send 1 100
    compose up -d agent backend
    wait_for has_received 100
    compose pause backend
    send 101 200
    wait_for has_read 200
    sleep 3 # Longer than the flush interval, so that the request is sent
    kill_and_restart_agent
    sleep 5 # The agent loads the chunk from disk and sends it again
    compose unpause backend
    wait_for_empty_buffer
}

failover() {
    export AGENT_CONFIG=./failover.yaml
    compose up -d agent backend backend-2
    send 1 100
    wait_for has_read 100
    wait_for_empty_buffer
    compose stop backend # And leave it stopped
    send 101 200
    wait_for has_read 200
    wait_for_empty_buffer
}

archive_replay() {
    export AGENT_CONFIG=./archive.yaml
    start_then_stop_backend 100
    send 101 200
    wait_for has_read 200
    wait_for_empty_buffer
    compose start backend
    send 201 300
    wait_for has_read 300
    wait_for_empty_buffer
    compose run --rm replay > "$WORK_DIR/replay.log" 2>&1
}

# --- Run a scenario and count the results

use_scenario() {
    name="$1"
    export COMPOSE_PROJECT_NAME="tf-docs-ha-${name//_/-}"
    export WORK_DIR="$ROOT_DIR/$name"
}

run_scenario() {
    trap 'exit 1' TERM # Finish the current command first
    use_scenario "$1"
    mkdir -p "$WORK_DIR"
    touch "$WORK_DIR/app.log"

    "$name" > /dev/null

    compose --profile failover stop backend backend-2 # Writes everything it has received
    { received backend || true; received backend-2 || true; } | sort > "$WORK_DIR/received"
    grep -o 'record [0-9]*' "$WORK_DIR/app.log" | sort > "$WORK_DIR/sent"

    printf '%-40s %5d %9d %8d %10d\n' "$2" \
        "$(wc -l < "$WORK_DIR/sent")" \
        "$(uniq "$WORK_DIR/received" | wc -l)" \
        "$(uniq "$WORK_DIR/received" | comm -23 "$WORK_DIR/sent" - | wc -l)" \
        "$(uniq -d "$WORK_DIR/received" | wc -l)" > "$WORK_DIR/result"
}

scenarios=(
    "outage:Disk buffer, agent killed in outage"
    "memory_buffer:Memory buffer, agent killed in outage"
    "retry_limit:Default retry limit"
    "full_buffer:Buffer full"
    "rejected:Backend rejects the request"
    "lost_answer:Agent killed before the answer"
    "failover:Two nodes, one stays down"
    "archive_replay:Archive, then replay all of it"
)

pids=()

remove_containers() {
    use_scenario "$1"
    compose logs --no-color agent backend backend-2 > "$ROOT_DIR/$name.log" || true
    compose --profile '*' down --volumes --timeout 1 > /dev/null || true
}

# Runs at the end, and also after a failure or Ctrl-C
clean_up() {
    trap '' INT TERM
    local pid scenario
    for pid in "${pids[@]}"; do
        kill "$pid" 2> /dev/null || true
        while kill -0 "$pid" 2> /dev/null; do sleep 0.5; done
    done
    for scenario in "${scenarios[@]}"; do
        remove_containers "${scenario%%:*}" &
    done
    wait
}
trap clean_up EXIT
trap 'exit 130' INT TERM

for scenario in "${scenarios[@]}"; do
    run_scenario "${scenario%%:*}" "${scenario#*:}" &
    pids+=("$!")
done
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done

printf '%-40s %5s %9s %8s %10s\n' scenario sent received missing duplicate
for scenario in "${scenarios[@]}"; do
    cat "$ROOT_DIR/${scenario%%:*}/result" || failed=1
done
exit "$failed"
