# Send Kubernetes Logs to OpenSearch

Use this guide if you run Kubernetes and want every container log searchable in OpenSearch, with the name of the pod that wrote it. You install the Telemetry Forge Agent with the upstream Fluent Bit Helm charts, run it without root, and use Transport Layer Security (TLS) for every connection that carries logs.

## Problem

Container logs stay on the node that wrote them, and disappear when the node goes. Collecting them needs access to files that belong to root, permission to ask Kubernetes about each pod, and a password for the log store. Each of these is easy to grant too widely.

## Architecture

```text
each node                                    one place
container logs -> collector DaemonSet  --->  aggregator StatefulSet  --->  OpenSearch
/var/log          tail input,          TLS   buffers on a volume,    TLS   logs-<namespace>-<date>
                  Kubernetes metadata        holds the password
```

The guide uses two charts from the [Fluent Bit Helm repository](https://github.com/fluent/helm-charts), both at version 1.2.0:

| Chart | Runs as | Job | Access |
| --- | --- | --- | --- |
| `fluent-bit-collector` | One pod on each node | Read log files and add pod details | Node logs, and read-only access to pods and namespaces |
| `fluent-bit-aggregator` | A StatefulSet | Buffer records and write them to OpenSearch | The OpenSearch password, and no Kubernetes access |

A node that someone else takes over holds no OpenSearch password, and one place holds your output settings.

### Permissions for Kubernetes metadata

The collector chart creates a service account and binds it to a ClusterRole, using role-based access control (RBAC). The role allows `get`, `list` and `watch` on `pods` and `namespaces`, which is all the `kubernetes` processor needs to add the namespace, pod name, container, image and labels to each record. The aggregator gets no role and no service account token.

### Reading log files without root

The agent image runs as user identifier (UID) 9876. On a node, container log files belong to `root:root` with mode `0640`, so only root and members of the root group can read them. The collector pod therefore adds the root group (group identifier 0) as a supplementary group, and keeps UID 9876.

!!! warning "The agent reports nothing when it cannot read the logs"
    Without the root group, the agent 26.12.3 starts, stays healthy and logs no error, but sends no records. If a new installation is silent, check that the collector can read a file:

    ```bash
    kubectl -n logging exec ds/fluent-bit-collector -- sh -c 'id; head -c 100 /var/log/containers/*.log'
    ```

The collector also records how far it has read in each file, in `/var/fluent-bit/data` on the node. Kubernetes creates that directory for root, so a small DaemonSet in this guide gives it to UID 9876 first.

### Secrets

`create-secrets.sh` creates a certificate authority (CA), certificates, passwords and a shared key, then stores them in Kubernetes Secrets:

| Secret | Holds | Used by |
| --- | --- | --- |
| `fluent-bit-collector` | CA certificate, shared key | Collectors |
| `fluent-bit-aggregator` | CA certificate, shared key, its certificate and key, OpenSearch user | Aggregator |
| `opensearch-server-tls` | CA certificate, OpenSearch certificate and key | OpenSearch |
| `opensearch-admin` | Administrator password | OpenSearch |

The collectors check the aggregator's certificate and name, and prove who they are with the shared key. The aggregator checks the OpenSearch certificate and name, and signs in as a user that can write to `logs-*` indices but cannot search them.

### Index names

Each namespace has its own index for each day, such as `logs-shop-2026.12.16`. You can then set retention and access by team. A Lua filter in the aggregator builds the first part of the name, and `logstash_format` adds the date.

## Complete Configuration

The collector reads the logs and forwards them:

```yaml
--8<-- "examples/kubernetes-opensearch/collector.yaml"
```

The aggregator receives them and writes to OpenSearch:

```yaml
--8<-- "examples/kubernetes-opensearch/aggregator.yaml"
```

??? example "Node directory for the collector: state-directory.yaml"
    ```yaml
    --8<-- "examples/kubernetes-opensearch/state-directory.yaml"
    ```

??? example "Certificates, passwords and Secrets: create-secrets.sh"
    ```bash
    --8<-- "examples/kubernetes-opensearch/create-secrets.sh"
    ```

??? example "The write-only OpenSearch user: create-writer.sh"
    ```bash
    --8<-- "examples/kubernetes-opensearch/create-writer.sh"
    ```

??? example "A single OpenSearch node for testing: opensearch.yaml"
    ```yaml
    --8<-- "examples/kubernetes-opensearch/opensearch.yaml"
    ```

??? example "The test application: app.yaml"
    ```yaml
    --8<-- "examples/kubernetes-opensearch/app.yaml"
    ```

## Run It

You need Git, Bash, Docker, [kind](https://kind.sigs.k8s.io/), `kubectl`, [Helm](https://helm.sh/) and OpenSSL. The test cluster used about 2 GB of memory in our runs.

Get the files:

```bash
git clone https://github.com/telemetryforge/documentation.git
```

```bash
cd documentation/examples/kubernetes-opensearch
```

Create a test cluster. The node image is the one we test with, from a mirror of Docker Hub:

```bash
kind create cluster --name telemetryforge-guide \
  --image mirror.gcr.io/kindest/node:v1.35.0@sha256:4613778f3cfcd10e615029370f5786704559103cf27bef934597ba562b269661
```

Create the Secrets and the `logging` namespace:

```bash
./create-secrets.sh
```

Start OpenSearch, wait for it, and create the write-only user. The first start can take a few minutes:

```bash
kubectl apply -f opensearch.yaml
```

```bash
kubectl -n logging rollout status deploy/opensearch --timeout=10m
```

```bash
./create-writer.sh
```

Prepare the node directory:

```bash
kubectl apply -f state-directory.yaml
```

```bash
kubectl -n logging rollout status daemonset/collector-state-directory
```

Install the aggregator, then the collector:

```bash
helm install fluent-bit-aggregator fluent-bit-aggregator \
  --repo https://fluent.github.io/helm-charts --version 1.2.0 \
  --namespace logging --values aggregator.yaml --wait
```

```bash
helm install fluent-bit-collector fluent-bit-collector \
  --repo https://fluent.github.io/helm-charts --version 1.2.0 \
  --namespace logging --values collector.yaml --wait
```

Start an application that writes four log lines:

```bash
kubectl apply -f app.yaml
```

Wait about 30 seconds, then search for its errors:

```bash
kubectl -n logging exec deploy/opensearch -- sh -c \
  'curl -sS --cacert config/certs/ca.crt -u "admin:$OPENSEARCH_INITIAL_ADMIN_PASSWORD" \
  "https://opensearch.logging.svc.cluster.local:9200/logs-shop-*/_search?q=payload.level:error&pretty"'
```

The result holds one record. This is its `_source`, without some of the fields, from one of our runs:

```json
{
  "@timestamp": "2026-12-16T21:37:13.738Z",
  "stream": "stdout",
  "payload": {
    "order_id": "A-1001",
    "level": "error",
    "message": "payment provider timeout"
  },
  "kubernetes": {
    "namespace_name": "shop",
    "pod_name": "checkout-559964657-jfbj9",
    "container_name": "checkout",
    "container_image": "mirror.gcr.io/library/busybox:1.37",
    "host": "telemetryforge-guide-control-plane",
    "labels": {
      "app_kubernetes_io/name": "checkout",
      "pod-template-hash": "559964657"
    }
  }
}
```

When you have finished, delete the test cluster:

```bash
kind delete cluster --name telemetryforge-guide
```

### Run the automated test

One command does all of the above in a new cluster, checks the result and deletes the cluster. It also needs `jq`, and takes about 4 minutes:

```bash
./scripts/run-example.sh kubernetes-opensearch
```

Run it from the root of the repository. It uses this image:

```bash
--8<-- "scripts/run-example.sh:image"
```

## Expected Output

The automated test prints:

```text
--8<-- "examples/kubernetes-opensearch/expected.txt"
```

It searches for the four records, shows the details that the collector added, checks the user of both agents, restarts the collector to check that nothing is sent twice, and confirms that the agent's OpenSearch user cannot search.

## Tuning

### Use your own cluster and OpenSearch

- Leave out `opensearch.yaml`, `create-writer.sh` and `app.yaml`.
- Create the `fluent-bit-collector` and `fluent-bit-aggregator` Secrets from your own certificates and passwords. The aggregator certificate must name `fluent-bit-aggregator.logging.svc.cluster.local`.
- Set `host`, `port` and `tls.ca_file` in `aggregator.yaml` to your OpenSearch service, and give its user the same permissions as `create-writer.sh` does.
- Set OpenSearch replicas and retention for the `logs-*` indices.
- This guide expects the containerd or CRI-O runtime. With the Docker runtime, also mount `/var/lib/docker/containers` in the collector.

### Change what you collect

| Setting | Effect |
| --- | --- |
| `exclude_path` | Leave out files. The guide leaves out the agents' own logs, so that an output error cannot feed itself |
| `fluentbit.io/exclude: "true"` pod annotation | A pod leaves itself out, because `k8s-logging.exclude` is on |
| `merge_log` | Parse JavaScript Object Notation (JSON) log lines into fields under `payload` |
| `annotations` | Add pod annotations to each record. They often make records much larger |

### Size the buffers

| Setting | Effect |
| --- | --- |
| `storage.total_limit_size` | How much each agent keeps while the next step is down |
| `persistence.size` | The aggregator volume. Keep it larger than its `storage.total_limit_size` |
| `replicas` (aggregator) | More than one replica shares the load. Each keeps its own buffer. Set `net.keepalive_max_recycle` on the collector output so that connections move between them |

In our test, the aggregator kept new records while it could not reach OpenSearch, was restarted during the outage, and delivered them when the connection returned.

## Limits

- **The test OpenSearch node is not for production.** It has one replica and no volume. If its pod is replaced, it loses the data and the write-only user.
- **The collector can read every file under `/var/log` on its node.** The root group also gives access to other files there that the group can read.
- **`hostPath` volumes are not allowed everywhere.** Clusters that enforce the `baseline` or `restricted` Pod Security Standards need an exception for the `logging` namespace.
- **The node directory needs a pod that runs as root.** Only its init container runs as root, to change the owner of that directory. To avoid it, prepare the directory when you build the node.
- **Records can be stored twice.** `generate_id` covers a retried request. It does not cover a file that is read again, for example if you delete the read positions: the same line can get a new identifier.
- **A long outage loses data.** The aggregator gives up on a batch after 20 retries, which takes a few hours with the default delays. Either agent drops its oldest records when its buffer reaches `storage.total_limit_size`, and records still on a lost node are gone.
- **Fields can clash.** Two applications in one namespace that use the same JSON field with different types cannot share an index. OpenSearch rejects the second record, and the aggregator logs the reason because `trace_error` is on. It then retries the whole batch until the retry limit. The other records in the batch are stored the first time.
- **New log files take up to 10 seconds to be found.** A pod that is created and deleted within that time can be missed.
- **The certificates last 30 days.** Use your certificate tooling for anything longer than a test.
