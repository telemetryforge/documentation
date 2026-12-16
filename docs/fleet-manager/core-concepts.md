# Core Concepts

## Organisation

An organisation holds your agents, tokens, members, notifications and audit log. You can belong to several organisations and switch between them in the left sidebar. Agent names must be unique within an organisation.

## Agent

An agent is one running instance that has registered with Fleet Manager. For each agent, Fleet Manager shows:

- Name, kind and version.
- Operating system, architecture, distribution and package type.
- Status, and when it was last seen.
- Labels.
- Total bytes in and out.
- The configuration file it registered with, and a diagram of the pipeline.
- Known security issues that affect its version.

Version, configuration and platform details are [recorded at registration](./connect-agents.md#details-are-recorded-once).

Telemetry Forge Agents register themselves with a built-in plugin. Upstream Fluent Bit has no such plugin, so it needs a custom integration with the [GraphQL API](./api.md).

### Status

| Status | Meaning |
| --- | --- |
| Running | The agent reported within the last minute. |
| Offline | The agent has not reported for a minute or more. |

Offline means that Fleet Manager has not heard from the agent. The agent may still be processing logs, for example if only its route to Fleet Manager is down.

The agent reports every 60 seconds by default, which leaves no margin before it counts as offline. Set `metrics_interval: 30` to avoid false changes of status.

### Throughput

Each agent reports the bytes its inputs have read and the bytes its outputs have delivered. Fleet Manager adds these up across restarts and shows the totals since registration. The difference shows how much filtering removes, but it also grows when outputs are failing. Totals are not a time series, so use your monitoring system for rates and alerts.

### Configuration

Fleet Manager shows the configuration file exactly as it is on disk. Variables such as `${FLEET_API_TOKEN}` are shown as written, not as their values. A password typed directly into the file is visible to every member of the organisation, so use variables for secrets.

Only the main file is reported, not the files it includes. The view is read-only.

## Labels

Labels are `key=value` pairs on an agent, such as `env=production`. They are how you organise a fleet: you can filter the agent list by them and limit notifications to them.

Set labels in the agent's configuration, where they apply when it registers, or in the user interface at any time.

Start with a few stable keys:

| Key | Example values |
| --- | --- |
| `env` | `dev`, `staging`, `production` |
| `platform` | `kubernetes`, `linux-vm`, `windows`, `edge` |
| `region` | `eu-west`, `us-east` |
| `team` | `payments`, `platform` |

Agree the spelling in advance. `prod` and `production` are different values.

## Tokens

| Scope | Use |
| --- | --- |
| `REGISTER_AGENT` | Lets new agents join one organisation. You create these. |
| `MANAGE_AGENT` | Lets one agent report. Created when the agent registers, and saved by the agent. |

One registration token can register many agents. Deleting it, or letting it expire, does not disconnect agents that have already registered.

## Members and roles

| Role | View | Create and update | Delete | Manage members |
| --- | --- | --- | --- | --- |
| Admin | Yes | Yes | Yes | Yes |
| Writer | Yes | Yes | No | No |
| Reader | Yes | No | No | No |

## Releases and security issues

Fleet Manager includes a catalogue of agent releases and known security issues, maintained by Telemetry Forge. It compares each agent's recorded version with the catalogue to show which issues affect it.

## Audit log

The audit log records changes in an organisation: who made the change, what they did, when, and to what. It covers agents, labels, tokens, members and notification settings.
