# Use Cases

Each guide solves one problem from start to finish with a complete configuration. The configuration and expected output on each page are the files that our tests run against the Telemetry Forge Agent image.

- **[Keep a log burst under control](log-sampling.md)** - Limit how many records a sudden burst of errors sends downstream
- **[Survive a backend outage](high-availability.md)** - Buffer records on disk while a backend is down, and know when records can still be lost or duplicated
- **[Manage agent configuration with Git](gitops-fleet.md)** - Change staging and production agents by merging pull requests
- **[Send Kubernetes logs to OpenSearch](kubernetes-opensearch.md)** - Collect every container log with its pod details, over TLS and without root

## Run the examples

You need Git, Bash and Docker. The Kubernetes example also needs kind, kubectl, Helm, OpenSSL and jq.

```bash
git clone https://github.com/telemetryforge/documentation.git
cd documentation
./scripts/run-example.sh --all
```

To test another agent version, set `AGENT_IMAGE`:

```bash
AGENT_IMAGE=ghcr.io/telemetryforge/agent:<version> ./scripts/run-example.sh log-sampling
```
