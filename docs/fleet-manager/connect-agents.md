# Connect an Agent

This page connects a Telemetry Forge Agent to Fleet Manager using the `telemetryforge` custom plugin, which is built into the agent. The plugin is not part of upstream Fluent Bit.

???+ warning "The agent cannot connect directly over HTTPS yet"

    The plugin does not encrypt its connection, even when `api_url` starts with `https://`. The hosted service drops the connection, and the token has already been sent unencrypted. This was tested on agent versions 26.7.3 to 26.12.3.

    Until this is fixed, do not set `api_url` to `https://manager.telemetryforge.io/graphql`. Run the small [relay](#2-run-a-tls-relay) below next to the agent, so that traffic is encrypted before it leaves the host.

## Before you start

You need:

- An account on <https://manager.telemetryforge.io>.
- A role that can create tokens in your organisation: Admin or Writer.
- Docker, for the example on this page.
- Outbound HTTPS access to `manager.telemetryforge.io`.

## 1. Create a registration token

1. Log in to <https://manager.telemetryforge.io>.
2. Select your organisation in the left sidebar, or create one.
3. Open **Settings**, then **Tokens**, and select **Create Token**.
4. Enter a name, choose when the token expires, and create it.
5. Copy the token. It is shown only once.

![Create a registration token](../assets/fleet-manager/create-register-agent-token-form.png)

Keep the token out of the configuration file, because Fleet Manager displays that file. Put it in a file named `agent.env` that only you can read:

```text
FLEET_API_TOKEN=<your registration token>
```

```bash
chmod 600 agent.env
```

## 2. Run a TLS relay

The relay accepts requests from the agent and forwards them to Fleet Manager over Transport Layer Security (TLS). This example uses NGINX.

Create `fleet-relay.conf`:

```nginx
server {
    listen 8081;

    location = /graphql {
        proxy_pass https://manager.telemetryforge.io;
        proxy_set_header Host manager.telemetryforge.io;
        proxy_ssl_server_name on;
        proxy_ssl_name manager.telemetryforge.io;
        proxy_ssl_verify on;
        proxy_ssl_trusted_certificate /etc/ssl/certs/ca-certificates.crt;
    }
}
```

Start it on a private Docker network:

```bash
docker network create fleet
docker run -d --name fleet-relay --network fleet \
  -v "$PWD/fleet-relay.conf:/etc/nginx/conf.d/default.conf:ro" \
  nginx:stable
```

Traffic between the agent and the relay is not encrypted. Keep both on the same host, and do not publish the relay's port.

## 3. Configure the agent

Create `fluent-bit.yaml`:

```yaml
service:
  flush: 1
  log_level: info

customs:
  - name: telemetryforge
    api_url: http://fleet-relay:8081/graphql
    api_token: ${FLEET_API_TOKEN}
    agent_name: docs-agent-01
    metrics_interval: 30
    session_store_path: /var/lib/fluentbit/telemetryforge
    label:
      - env=dev
      - region=eu-west

pipeline:
  inputs:
    - name: dummy
      tag: demo.logs
      dummy: '{"message":"hello from the fleet"}'

  outputs:
    - name: stdout
      match: demo.logs
```

Always set `api_url`. The built-in default, `https://api.telemetryforge.io/graphql`, does not resolve.

## 4. Start the agent

The agent saves its identity in `session_store_path`. The container runs as user ID 9876 and cannot create that directory itself, so prepare a volume first:

```bash
docker volume create fleet-session
docker run --rm --user 0 --entrypoint chown \
  -v fleet-session:/session \
  ghcr.io/telemetryforge/agent:26.12.3 9876:9876 /session
```

Start the agent:

```bash
docker run -d --name docs-agent-01 --network fleet \
  --env-file agent.env \
  -v "$PWD/fluent-bit.yaml:/fluent-bit/etc/fluent-bit.yaml:ro" \
  -v fleet-session:/var/lib/fluentbit/telemetryforge \
  ghcr.io/telemetryforge/agent:26.12.3 \
  -c /fluent-bit/etc/fluent-bit.yaml
```

Check the log:

```bash
docker logs docs-agent-01 2>&1 | grep telemetryforge
```

A successful registration includes these lines:

```text
[ info] [input:telemetryforge:telemetryforge.1] agent registered successfully!
[ info] [input:telemetryforge:telemetryforge.1] session saved successfully
[ info] [input:telemetryforge:telemetryforge.1] metrics reporting enabled: interval=30 seconds, collector_id=0
```

The agent now appears under **Agents** with the status **Running**.

![Agents list](../assets/fleet-manager/agents-list-with-running-agent.png)

## Options

| Option | Default | Description |
| --- | --- | --- |
| `api_url` | `https://api.telemetryforge.io/graphql` | Fleet Manager API address. Always set it: the default does not resolve. |
| `api_token` | None | Registration token. Required, even after the agent has registered. |
| `agent_name` | Hostname plus the start of the machine ID | Name in Fleet Manager. Must be unique in the organisation and a valid hostname: letters, digits, hyphens and dots. |
| `agent_kind` | `fluentdo` | Kind to report: `telemetryforge`, `fluentdo` or `fluentbit`. The first two both show as **Telemetry Forge**. |
| `metrics_interval` | `60` | Seconds between reports. Use `30`; see [Agent status](./core-concepts.md#status). |
| `session_store_path` | `/var/lib/fluentbit/telemetryforge`, or `C:\ProgramData\fluentbit\telemetryforge` on Windows | Directory for the saved identity. Must be writable and survive restarts. |
| `proxy` | None | HTTP proxy, as `http://host:port`. |
| `label` | None | Label as `key=value`. Use a list for more than one. |

## What to expect after registration

### Registration failures stop the agent

If an agent has no saved identity and cannot register, the whole agent exits, including log collection. Common causes are an unreachable `api_url`, an invalid or expired token, and a name that is already taken.

After registration this risk is gone. An agent with a saved identity starts and keeps processing logs when Fleet Manager is unreachable, and even if the registration token has been deleted.

For production, register each agent and confirm its session is saved before you rely on it.

### Details are recorded once

Fleet Manager records the version, configuration and configured labels when an agent registers. It does not currently pick up later changes, including upgrades. After a restart, the agent log shows `config_cannot_be_set` and `failed to update agent`. Log processing, status and throughput are not affected.

You can still change labels [in the user interface](./operations-guide.md#change-labels). To refresh the version and configuration, register the agent again:

1. Delete the agent in Fleet Manager.
2. Stop the agent.
3. Delete the contents of its `session_store_path`.
4. Start the agent with a valid registration token.

The agent gets a new entry, so its byte totals start again and labels added in the user interface are lost.

For the example on this page, after deleting the agent in Fleet Manager:

```bash
docker stop docs-agent-01
docker run --rm --entrypoint sh -v fleet-session:/session \
  ghcr.io/telemetryforge/agent:26.12.3 -c 'rm -rf /session/*'
docker start docs-agent-01
```

## Troubleshooting

| Log message | Cause | Fix |
| --- | --- | --- |
| `broken connection to manager.telemetryforge.io:443` | `api_url` uses `https://` | Use the [relay](#2-run-a-tls-relay), then replace the exposed token. |
| `agent_name_taken` | Another agent has this name, or the saved identity was lost | Use a different name, or delete the old agent first. |
| `invalid_agent_name` | The name is not a valid hostname, for example it contains `_` | Set `agent_name` to a valid name. |
| `token_not_found` while registering | The token is wrong or was deleted | Create a new token. |
| `token_not_found` while running | The agent was deleted in Fleet Manager | Register it again, as described above. |
| `could not initialize session store` | `session_store_path` is not writable | Fix the ownership. Otherwise the next start fails with `agent_name_taken`. |
| `config_cannot_be_set` | Details changed after registration | See [Details are recorded once](#details-are-recorded-once). |
