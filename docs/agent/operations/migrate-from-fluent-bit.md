# Migrating from Fluent Bit

The Telemetry Forge Agent is built from upstream Fluent Bit, so your configuration files and most plugins work as they are. This page covers what differs and how to move.

??? info "Acronyms used on this page"
    - `SQL`: Structured Query Language

## What differs

| | Upstream Fluent Bit | Telemetry Forge Agent |
| - | ------------------- | --------------------- |
| Binary in packages | `/opt/fluent-bit/bin/fluent-bit` | `/opt/telemetryforge-agent/bin/fluent-bit` |
| Configuration directory and service name | `/etc/fluent-bit`, `fluent-bit` | The same |
| Container image | `fluent/fluent-bit` | `ghcr.io/telemetryforge/agent` |
| User in the container | `root` | User ID 9876 (`-slim` runs as `root`) |
| Plugins | Upstream set | [Some left out](#plugins-that-the-agent-leaves-out), [some added](../features/index.md) |

Releases are based on different upstream versions. Check [Version Mapping](../version-mapping.md) so that you do not move to an older Fluent Bit than you run now.

## 1. Check your configuration

Run the agent against your current files without starting it:

```bash
docker run --rm -v "/etc/fluent-bit:/etc/fluent-bit:ro" \
  ghcr.io/telemetryforge/agent:26.12.3 -c /etc/fluent-bit/fluent-bit.conf --dry-run
```

Read the whole output: a missing parsers file is reported as an error, but the check still exits with code 0.

A plugin that the agent does not include gives this error:

```text
[error] [config] section 'checklist' tried to instance a plugin name that doesn't exist
[error] configuration file contains errors, aborting.
```

Only the first missing plugin is reported, so run the check again after each change.

Also search your files for `streams_file`. The agent has no stream processor. It reads the rest of the file, reports success and does not run your stream tasks:

```bash
grep -rn 'streams_file' /etc/fluent-bit
```

## 2. Move a container

Change the image, then check two things:

- The agent runs as user ID 9876. It needs permission to read your log files, and to write to volumes that hold file positions and buffers. See [Kubernetes log file access](../use-cases/kubernetes-opensearch.md).
- The image based on Universal Base Image has no plugins that you added to the upstream image. Plugins loaded with `-e` must be built for this image.

With the upstream Helm chart, set `image.repository` and `image.tag`, as in [Upgrade](./upgrade.md#kubernetes-with-helm).

## 3. Move a Linux package

The agent package cannot be installed next to the upstream package, because both own `/etc/fluent-bit/fluent-bit.conf` and the `fluent-bit` service. Installing over it fails with `trying to overwrite '/etc/fluent-bit/fluent-bit.conf'`.

On Debian and Ubuntu:

```bash
sudo cp -a /etc/fluent-bit /root/fluent-bit.backup
sudo systemctl disable --now fluent-bit
sudo apt-get remove fluent-bit
sudo apt-get install ./telemetryforge-agent_26.12.3_amd64.deb
sudo systemctl daemon-reload
sudo systemctl enable --now fluent-bit
```

Use `remove` and not `purge`, so that your configuration stays. Stop the service before you remove the package: removing it does not stop the running agent.

See [Upgrade](./upgrade.md#get-a-package) for where to get the package.

## Plugins that the agent leaves out

| Plugin | What you can do |
| ------ | --------------- |
| `netif`, `thermal` inputs | Use `node_exporter_metrics`, which reports network and temperature metrics |
| `nginx_metrics` input | Run an NGINX exporter and read it with `prometheus_scrape` |
| `checklist`, `geoip2`, `nightfall`, `wasm` and `alter_size` filters | Keep them on an upstream Fluent Bit that forwards to the agent, or do the same work with the `lua` filter |
| `docker`, `docker_events`, `exec_wasi`, `mqtt` and `serial` inputs | Keep them on an upstream Fluent Bit that forwards to the agent |
| `logdna`, `td`, `vivo_exporter` and `pgsql` outputs | Use the `http` output if the service has a suitable endpoint, or forward to an upstream Fluent Bit |
| Stream processor | Use `log_to_metrics` for counts and measurements. The `sql` processor selects fields but does not aggregate. |
| Go output plugins | Not supported |

The full list is in [Attack Surface Reduction](../security.md#attack-surface-reduction). If you need a plugin built in, [contact us](mailto:info@telemetryforge.io).

## Keep a plugin on upstream Fluent Bit

In this example, the old configuration uses the `checklist` filter. Upstream Fluent Bit keeps that filter and sends the records to the agent with the `forward` protocol.

```bash
./scripts/run-example.sh migrate-fluent-bit
```

The old configuration:

```yaml
--8<-- "examples/migrate-fluent-bit/old.yaml"
```

Upstream Fluent Bit:

```yaml
--8<-- "examples/migrate-fluent-bit/upstream.yaml"
```

The agent:

```yaml
--8<-- "examples/migrate-fluent-bit/agent.yaml"
```

The upstream image:

```bash
--8<-- "examples/migrate-fluent-bit/run.sh:upstream-image"
```

Output:

```text
--8<-- "examples/migrate-fluent-bit/expected.txt"
```

## Limits

- The example sends records over a private network without encryption. Between hosts, turn on `tls` and set a shared key.
- Installing over an upstream package was tested on Debian 12 with Fluent Bit 4.2.4.
