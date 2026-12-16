#!/bin/bash
# Called by scripts/run-example.sh, which sets AGENT_IMAGE and WORK_DIR.
# Runs a staging and a production agent against a local Git server, then changes
# the repository and reports what each agent emits.
set -euo pipefail
umask 022

PREFIX="gitops-fleet-$$"
RELAY_IMAGE=ghcr.io/nginx/nginx-unprivileged:stable-alpine
EXAMPLE="$PWD"
REPO="$WORK_DIR/work"

# Do not use the Git settings of the machine that runs this.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=example GIT_AUTHOR_EMAIL=example@example.com
export GIT_COMMITTER_NAME=example GIT_COMMITTER_EMAIL=example@example.com

containers=("$PREFIX-git" "$PREFIX-relay" "$PREFIX-staging" "$PREFIX-production")
cleanup() {
    for name in staging production; do
        docker logs "$PREFIX-$name" > "$WORK_DIR/$name.log" 2>&1 || true
    done
    docker rm -f "${containers[@]}" > /dev/null 2>&1 || true
    docker volume rm "$PREFIX-staging" "$PREFIX-production" > /dev/null 2>&1 || true
    docker network rm "$PREFIX" > /dev/null 2>&1 || true
    docker rmi "$PREFIX-git" > /dev/null 2>&1 || true
}
trap cleanup EXIT

wait_for() { # wait_for <description> <command>...
    local description="$1"
    shift
    for _ in $(seq 60); do
        if "$@" > /dev/null 2>&1; then return 0; fi
        sleep 1
    done
    echo "ERROR: timed out waiting for $description" >&2
    return 1
}

log_count() { docker logs "$PREFIX-$1" 2>&1 | grep -c -- "$2" || true; }
has_logged() { [[ "$(log_count "$1" "$2")" -ge "$3" ]]; }
stopped() { [[ "$(docker inspect -f '{{.State.Running}}' "$PREFIX-$1")" == "false" ]]; }

# Records written since the last configuration load, or since the first rejection
# of a new one. A rejected configuration is tried again at every interval.
recent_records() {
    docker logs "$PREFIX-$1" 2>&1 | awk '
        /committed reloaded configuration/ { n = 0; halted = 0; next }
        /Reloading is halted/ { if (!halted) n = 0; halted = 1; next }
        /^\{"date"/ { record[++n] = $0 }
        END { for (i = 1; i <= n; i++) print record[i] }'
}
has_records() { [[ "$(recent_records "$1" | wc -l)" -ge 4 ]]; }
emits() { # The levels that an agent currently sends
    wait_for "records from $1" has_records "$1" || return 1
    recent_records "$1" | grep -o '"level":"[a-z]*"' | cut -d'"' -f4 | sort -u | paste -sd,
}
report() {
    local staging production
    staging="$(emits staging)"
    production="$(emits production)"
    printf '  staging emits: %-10s  production emits: %s\n' "$staging" "$production"
}

# Wait until an agent has loaded its <n>th configuration.
loaded() { wait_for "$1 to load configuration $2" has_logged "$1" 'committed reloaded configuration' "$2"; }

commit_change() { # commit_change <file in changes/> <message>
    cat "$EXAMPLE/changes/$1.yaml" >> "$REPO/fluent-bit.yaml"
    git -C "$REPO" commit -qam "$2"
}
validate() {
    if "$REPO/ci/validate.sh" "$REPO/fluent-bit.yaml" >> "$WORK_DIR/validate.log" 2>&1; then
        echo "  ci/validate.sh: PASS"
    else
        echo "  ci/validate.sh: FAIL ($(grep '^FAIL' "$WORK_DIR/validate.log" | tail -n 1 | cut -d' ' -f2-))"
    fi
}

start_agent() { # start_agent <environment>, which is also the branch
    docker volume create "$PREFIX-$1" > /dev/null
    docker run --rm --user 0 --entrypoint chown -v "$PREFIX-$1:/state" "$AGENT_IMAGE" 9876:9876 /state
    docker run -d --name "$PREFIX-$1" --network "$PREFIX" \
        -e ENVIRONMENT="$1" \
        -e GIT_REPO="http://git-relay:8080/fleet-config.git" \
        -e GIT_POLL_INTERVAL=3 \
        -v "$EXAMPLE/agent.yaml:/example/agent.yaml:ro" \
        -v "$PREFIX-$1:/var/lib/fluent-bit/git-config" \
        "$AGENT_IMAGE" -c /example/agent.yaml > /dev/null
}

# The repository, with one branch for each environment
git init -q --bare -b production "$WORK_DIR/repos/fleet-config.git"
git init -q -b production "$REPO"
cp -R "$EXAMPLE/config-repo/." "$REPO/"
git -C "$REPO" add -A
git -C "$REPO" commit -qm "Initial configuration"
git -C "$REPO" remote add origin "$WORK_DIR/repos/fleet-config.git"
git -C "$REPO" push -q origin production production:staging
git -C "$REPO" switch -q -c staging

# A private Git server, and the relay that holds its password
password="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
docker build -q -t "$PREFIX-git" "$EXAMPLE/git-server" > "$WORK_DIR/build.log"
docker network create "$PREFIX" > /dev/null
docker run -d --name "$PREFIX-git" --network "$PREFIX" --network-alias git-server \
    -e GIT_PASSWORD="$password" -v "$WORK_DIR/repos:/repos:ro" "$PREFIX-git" > /dev/null
docker run -d --name "$PREFIX-relay" --network "$PREFIX" --network-alias git-relay \
    -e GIT_UPSTREAM="http://git-server:8080/cgi-bin/git/" \
    -e GIT_BASIC_AUTH="$(printf 'git:%s' "$password" | base64 | tr -d '\n')" \
    -v "$EXAMPLE/git-relay.conf.template:/etc/nginx/templates/default.conf.template:ro" \
    "$RELAY_IMAGE" > /dev/null

echo "== Check the configuration"
validate
docker run --rm -e ENVIRONMENT=staging -e GIT_REPO=http://git-relay:8080/fleet-config.git \
    -e GIT_POLL_INTERVAL=60 -e FLEET_API_TOKEN=not-a-token -e AGENT_NAME=example-01 \
    -v "$EXAMPLE/agent-fleet.yaml:/example/agent-fleet.yaml:ro" \
    "$AGENT_IMAGE" -c /example/agent-fleet.yaml --dry-run > "$WORK_DIR/fleet-dry-run.log" 2>&1
echo "  agent-fleet.yaml: can be read"

echo "== Start both agents"
start_agent staging
start_agent production
loaded staging 1
loaded production 1
report

echo "== Commit to staging: drop debug records"
git -C "$REPO" switch -q staging
commit_change drop-debug "Drop debug records"
validate
git -C "$REPO" push -q origin staging
loaded staging 2
report

echo "== Promote staging to production"
git -C "$REPO" switch -q production
git -C "$REPO" merge -q --no-ff -m "Promote staging to production" staging
git -C "$REPO" push -q origin production
loaded production 2
report

echo "== Push a misspelt plugin name to staging"
git -C "$REPO" switch -q staging
git -C "$REPO" merge -q --ff-only production
commit_change unknown-plugin "Drop cache messages"
validate
git -C "$REPO" push -q origin staging
wait_for "staging to reject it" has_logged staging 'Reloading is halted' 1
report
git -C "$REPO" revert --no-edit HEAD > /dev/null
git -C "$REPO" push -q origin staging
loaded staging 3
echo "== Revert it"
report

echo "== Push a missing parser to staging"
commit_change missing-parser "Parse the message"
validate
git -C "$REPO" push -q origin staging
wait_for "the staging agent to stop" stopped staging
echo "  staging agent stopped"
git -C "$REPO" revert --no-edit HEAD > /dev/null
git -C "$REPO" push -q origin staging
docker start "$PREFIX-staging" > /dev/null
wait_for "the staging agent to stop again" stopped staging
echo "  reverted and restarted: stopped again"

echo "== Recreate the staging agent with an empty config_dir"
docker rm "$PREFIX-staging" > /dev/null
docker volume rm "$PREFIX-staging" > /dev/null
start_agent staging
loaded staging 1
report

echo "== Look for the Git password on the agents"
for name in staging production; do
    docker logs "$PREFIX-$name" > "$WORK_DIR/$name-seen" 2>&1
    docker inspect "$PREFIX-$name" >> "$WORK_DIR/$name-seen"
    docker cp "$PREFIX-$name:/var/lib/fluent-bit/git-config" - >> "$WORK_DIR/$name-seen"
done
found=no
# Not grep -q: it would stop early, and hide a failure to read a file.
if grep -a -- "$password" "$WORK_DIR/staging-seen" "$WORK_DIR/production-seen" > /dev/null; then
    found=yes
fi
echo "  password in agent logs, settings or config_dir: $found"
