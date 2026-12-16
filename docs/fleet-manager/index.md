# Fleet Manager

![Fleet Manager card](../assets/cards/fleet-manager-card.svg){ .product-hero-image }

Fleet Manager gives you one inventory of your Telemetry Forge Agents: what is running, where, on which version, and whether it is still reporting.

Use it to:

- See which agents are running and which have gone offline.
- Find agents by label, version, operating system, distribution or package type.
- Read the configuration each agent registered with, including a diagram of its pipeline.
- Compare the bytes each agent reads with the bytes it delivers.
- Find agents on versions with known security issues, and get notified about new ones.
- Review who changed what in an audit log.

Fleet Manager is available as a hosted service at <https://manager.telemetryforge.io>. [Contact us](mailto:info@telemetryforge.io) to discuss running it on your own infrastructure.

## How it fits together

Agents connect out to Fleet Manager. Each agent registers itself with a token, then reports its throughput at a regular interval. Agents run wherever they can reach Fleet Manager: containers, virtual machines, bare metal or edge devices.

Fleet Manager reports on agents. It does not send configuration to them. To deliver configuration from a central place, use [Git Configuration Auto-Reload](../agent/features/git-config-auto-reload.md) on the agent, and Fleet Manager to check that agents are still reporting. See [Deliver configuration from Git](./use-cases.md#deliver-configuration-from-git).

## Documentation

1. [Connect an Agent](./connect-agents.md): register your first agent.
2. [Core Concepts](./core-concepts.md): organisations, agents, labels, tokens and roles.
3. [Operations Guide](./operations-guide.md): day-to-day tasks in the user interface.
4. [Common Use Cases](./use-cases.md): worked examples using labels, filters and notifications.
5. [GraphQL API](./api.md): query your fleet, or register agents from a custom integration.
6. [Comparison](./comparisons/index.md): how Fleet Manager differs from other approaches.

## Planned

???+ note "Not available today"

    Nothing in this section exists in Fleet Manager yet. Do not plan around it. [Contact us](mailto:info@telemetryforge.io) if any of it matters to you.

- **Groups**: named collections of agents. Use [labels](./core-concepts.md#labels) today.
- **Configuration revisions**: versioned configurations stored in Fleet Manager and assigned to agents. Use Git today.
- **Rollouts**: staged delivery of a revision to part of the fleet before the rest.
- **Rollback**: returning agents to an earlier revision from Fleet Manager. Revert the commit in Git today.
