# GraphQL API

Fleet Manager has a GraphQL API at `https://manager.telemetryforge.io/graphql`. The user interface uses the same API.

To connect a Telemetry Forge Agent, use the [built-in plugin](./connect-agents.md) instead. The calls on this page are for custom integrations, such as adding upstream Fluent Bit to your inventory.

Send the token as the whole value of the `Authorization` header. Do not add `Bearer`.

## Register an agent

This call needs a `REGISTER_AGENT` token. Create `payload.json`:

```json
{
  "query": "mutation($in: CreateAgentInput!) { createAgent(in: $in) { id token createdAt } }",
  "variables": {
    "in": {
      "kind": "FLUENTBIT",
      "name": "docs-agent-api",
      "version": "5.1.5",
      "config": "{\"service\":{\"flush\":1,\"log_level\":\"info\"},\"pipeline\":{\"inputs\":[{\"name\":\"tail\",\"tag\":\"demo.logs\",\"path\":\"/var/log/*.log\",\"read_from_head\":true}],\"outputs\":[{\"name\":\"stdout\",\"match\":\"demo.logs\"}]}}",
      "os": "linux",
      "arch": "amd64",
      "distro": "ubuntu/24.04",
      "packageType": "PACKAGE",
      "labels": { "env": "dev" }
    }
  }
}
```

With the token in the `FLEET_API_TOKEN` environment variable, send it:

```bash
curl -sS https://manager.telemetryforge.io/graphql \
  -H 'Content-Type: application/json' \
  -H "Authorization: $FLEET_API_TOKEN" \
  --data @payload.json
```

The response contains the agent's ID and its own `MANAGE_AGENT` token. Store that token securely: it is shown only once, and every later call for this agent needs it.

## Report throughput

An agent shows as **Offline** unless it reports at least once a minute. With the agent's own token in `AGENT_TOKEN`:

```bash
curl -sS https://manager.telemetryforge.io/graphql \
  -H 'Content-Type: application/json' \
  -H "Authorization: $AGENT_TOKEN" \
  --data '{"query":"mutation($in: AddMetricsInput!) { addMetrics(in: $in) }","variables":{"in":{"timestamp":"'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'","inputBytesTotal":2048,"outputBytesTotal":1024}}}'
```

A successful call returns:

```json
{"data":{"addMetrics":null}}
```

Send running totals since the process started, not the change since the last call. The timestamp must be within the last 30 seconds, so keep the host's clock correct.

## Limits

Version, configuration, operating system and architecture cannot be changed after registration. To record new values, delete the agent and register it again.
