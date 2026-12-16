#!/bin/bash
# Create an OpenSearch user that can only write to the log indices.
set -euo pipefail

api=https://opensearch.logging.svc.cluster.local:9200/_plugins/_security/api
password="$(kubectl -n logging get secret fluent-bit-aggregator \
    -o jsonpath='{.data.password}' | base64 -d)"

# Send standard input to the security API as the administrator.
# The variables in single quotes are expanded inside the pod.
# shellcheck disable=SC2016
put() {
    kubectl -n logging exec -i deploy/opensearch -- sh -c \
        'curl -sS --fail-with-body --cacert config/certs/ca.crt \
            -u "admin:$OPENSEARCH_INITIAL_ADMIN_PASSWORD" \
            -X PUT -H "Content-Type: application/json" --data-binary @- "$0"' "$api/$1"
    echo
}

put roles/log_writer <<JSON
{
  "cluster_permissions": ["cluster_composite_ops"],
  "index_permissions": [
    {"index_patterns": ["logs-*"], "allowed_actions": ["create_index", "write", "indices:admin/mapping/put"]}
  ]
}
JSON
put internalusers/fluent-bit <<JSON
{"password": "$password"}
JSON
put rolesmapping/log_writer <<JSON
{"users": ["fluent-bit"]}
JSON
