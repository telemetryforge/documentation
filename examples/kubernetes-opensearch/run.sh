#!/bin/bash
# Called by scripts/run-example.sh, which sets AGENT_IMAGE and WORK_DIR.
# Needs Docker, kind, kubectl, Helm, OpenSSL and jq.
set -euo pipefail

CLUSTER="kubernetes-opensearch-$$-$RANDOM"
# The same node image as the page. mirror.gcr.io avoids Docker Hub rate limits.
NODE_IMAGE=mirror.gcr.io/kindest/node:v1.35.0@sha256:4613778f3cfcd10e615029370f5786704559103cf27bef934597ba562b269661
CHARTS=https://fluent.github.io/helm-charts
CHART_VERSION=1.2.0
export KUBECONFIG="$WORK_DIR/kubeconfig"

# Keep the pod logs for the runner to print, then delete the cluster
cleanup() {
    status=$?
    if [[ $status -ne 0 ]]; then
        kubectl get pods -A > "$WORK_DIR/pods.log" 2>&1 || true
        kubectl -n logging logs deploy/opensearch --tail=100 > "$WORK_DIR/opensearch.log" 2>&1 || true
        for app in fluent-bit-collector fluent-bit-aggregator; do
            kubectl -n logging logs -l "app.kubernetes.io/name=$app" --tail=100 \
                > "$WORK_DIR/$app.log" 2>&1 || true
        done
    fi
    kind delete cluster --name "$CLUSTER" >> "$WORK_DIR/kind.log" 2>&1 || true
}
trap cleanup EXIT

# AGENT_IMAGE is repository:tag, with an optional @digest
reference="${AGENT_IMAGE%@*}"
image_values=(--set "image.repository=${reference%:*}" --set "image.tag=${reference##*:}")
if [[ "$AGENT_IMAGE" == *@* ]]; then
    image_values+=(--set "image.digest=${AGENT_IMAGE#*@}")
fi

# Standard output is compared with expected.txt, so send progress to a file.
# Descriptor 3 keeps a way to the CI log, which shows standard error.
exec 3>&2
{
    kind create cluster --name "$CLUSTER" --image "$NODE_IMAGE" --wait 120s
    ./create-secrets.sh
    kubectl apply -f opensearch.yaml
    started=$SECONDS
    kubectl -n logging rollout status deploy/opensearch --timeout=600s
    echo "OpenSearch ready after $((SECONDS - started))s" >&3
    ./create-writer.sh
    kubectl apply -f state-directory.yaml
    kubectl -n logging rollout status daemonset/collector-state-directory --timeout=120s
    for release in aggregator collector; do
        helm install "fluent-bit-$release" "fluent-bit-$release" --repo "$CHARTS" \
            --version "$CHART_VERSION" --namespace logging \
            --values "$release.yaml" "${image_values[@]}" --wait --timeout 5m
    done
    kubectl apply -f app.yaml
    kubectl -n shop rollout status deploy/checkout --timeout=120s
} > "$WORK_DIR/setup.log" 2>&1

# Search as the administrator, verifying the certificate.
# The variables in single quotes are expanded inside the pod.
# shellcheck disable=SC2016
search() {
    kubectl -n logging exec deploy/opensearch -- sh -c \
        'curl -sS --cacert config/certs/ca.crt -u "admin:$OPENSEARCH_INITIAL_ADMIN_PASSWORD" "$0"' \
        "https://opensearch.logging.svc.cluster.local:9200/$1"
}

for _ in $(seq 60); do
    search 'logs-shop-*/_search?sort=@timestamp' > "$WORK_DIR/search.json"
    [[ "$(jq '.hits.total.value // 0' "$WORK_DIR/search.json")" -ge 4 ]] && break
    sleep 2
done
if [[ "$(jq '.hits.total.value // 0' "$WORK_DIR/search.json")" -lt 4 ]]; then
    echo "No test records arrived in OpenSearch"
    exit 1
fi

jq -r '
    "records: \(.hits.total.value // 0)",
    "index: \(.hits.hits[0]._index | sub("[0-9]{4}\\.[0-9]{2}\\.[0-9]{2}$"; "YYYY.MM.DD"))",
    (.hits.hits[0]._source.kubernetes |
        "namespace: \(.namespace_name)",
        "container: \(.container_name)",
        "label: app_kubernetes_io/name=\(.labels["app_kubernetes_io/name"])"),
    (.hits.hits[]._source.payload | "message: \(.level) \(.message)")
' "$WORK_DIR/search.json"

for workload in daemonset/fluent-bit-collector statefulset/fluent-bit-aggregator; do
    echo "${workload#*/} user: $(kubectl -n logging exec "$workload" -- id -u)"
done

# A restarted collector carries on where it stopped, so nothing is sent twice
kubectl -n logging rollout restart daemonset/fluent-bit-collector >> "$WORK_DIR/setup.log"
kubectl -n logging rollout status daemonset/fluent-bit-collector --timeout=120s >> "$WORK_DIR/setup.log"
sleep 20
search 'logs-shop-*/_count' | jq -r '"records after a collector restart: \(.count)"'

# The agent's own user may write, but not read
password="$(kubectl -n logging get secret fluent-bit-aggregator \
    -o jsonpath='{.data.password}' | base64 -d)"
status="$(printf 'user = "fluent-bit:%s"\n' "$password" | kubectl -n logging exec -i deploy/opensearch -- \
    curl -sS -o /dev/null -w '%{http_code}' --cacert config/certs/ca.crt -K - \
    'https://opensearch.logging.svc.cluster.local:9200/logs-shop-*/_search')"
echo "search as fluent-bit user: HTTP $status"
