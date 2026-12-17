#!/bin/bash
# Called by scripts/run-example.sh, which sets AGENT_IMAGE and WORK_DIR.
# Sends the same traces to a tail sampler and a probabilistic sampler and lists
# the spans that each one keeps.
set -euo pipefail

name="tail-sampling-$$"
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT

sample() { # sample <configuration file>
    local config="$1" port log="$WORK_DIR/${1%.yaml}.log"
    cleanup
    docker run -d --name "$name" -p 127.0.0.1::4318 \
        -v "$PWD/$config:/example/fluent-bit.yaml:ro" \
        "$AGENT_IMAGE" -c /example/fluent-bit.yaml > /dev/null
    port="$(docker port "$name" 4318/tcp | head -n 1 | cut -d: -f2)"
    for _ in $(seq 30); do
        curl -sSf -o /dev/null -H 'Content-Type: application/json' \
            --data-binary @traces.json "http://127.0.0.1:$port/v1/traces" 2> /dev/null && break
        sleep 1
    done
    sleep 8 # Longer than twice decision_wait, so every decision has been made
    docker logs "$name" > "$log" 2>&1
}

kept() { # kept <log> <span name>
    if grep -q "\[span #[0-9]* '$2'\]" "$WORK_DIR/$1.log"; then echo kept; else echo dropped; fi
}

sample fluent-bit.yaml
sample probabilistic.yaml

printf '%-22s %-8s %s\n' span tail probabilistic
for span in list-products view-cart cart-database-query checkout gold-customer-search health-check; do
    printf '%-22s %-8s %s\n' "$span" "$(kept fluent-bit "$span")" "$(kept probabilistic "$span")"
done
