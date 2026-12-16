#!/bin/bash
# Create a certificate authority, two server certificates, two passwords, a shared
# key and the Kubernetes Secrets that hold them. Replace these with your own in production.
set -euo pipefail

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=Guide CA" \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign" \
    -keyout "$work/ca.key" -out "$work/ca.crt" 2>/dev/null
# A key and certificate for a server, signed by the CA
certificate() {
    openssl req -newkey rsa:2048 -nodes -subj "/CN=$1" \
        -keyout "$work/$1.key" -out "$work/$1.csr" 2>/dev/null
    printf 'subjectAltName=DNS:%s.logging.svc.cluster.local\nextendedKeyUsage=serverAuth\n' \
        "$1" > "$work/$1.ext"
    openssl x509 -req -in "$work/$1.csr" -CA "$work/ca.crt" -CAkey "$work/ca.key" \
        -CAcreateserial -days 30 -extfile "$work/$1.ext" -out "$work/$1.crt" 2>/dev/null
}
certificate opensearch
certificate fluent-bit-aggregator

# The suffix satisfies the OpenSearch password rules
printf '%s' "$(openssl rand -hex 16)-Aa1" > "$work/admin-password"
printf '%s' "$(openssl rand -hex 16)-Aa1" > "$work/writer-password"
printf '%s' "$(openssl rand -hex 32)" > "$work/shared-key"

kubectl create namespace logging
kubectl -n logging create secret generic opensearch-server-tls \
    --from-file="$work/ca.crt" \
    --from-file=tls.crt="$work/opensearch.crt" --from-file=tls.key="$work/opensearch.key"
kubectl -n logging create secret generic opensearch-admin \
    --from-file=password="$work/admin-password"
# The collectors get only what they need to reach the aggregator
kubectl -n logging create secret generic fluent-bit-collector \
    --from-file="$work/ca.crt" --from-file="$work/shared-key"
# The aggregator also gets its certificate and the OpenSearch user
kubectl -n logging create secret generic fluent-bit-aggregator \
    --from-file="$work/ca.crt" --from-file="$work/shared-key" \
    --from-file=tls.crt="$work/fluent-bit-aggregator.crt" \
    --from-file=tls.key="$work/fluent-bit-aggregator.key" \
    --from-literal=username=fluent-bit --from-file=password="$work/writer-password"
