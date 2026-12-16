# Comparison

Tools that help you run a fleet of agents fall into three broad types. This page covers where Fleet Manager fits, and when something else is a better choice.

| | Fleet Manager | Control planes that push configuration | Configuration management or GitOps alone |
| --- | --- | --- | --- |
| Inventory of running agents | Yes | Yes | Only what you deployed, not what is running |
| Status and throughput | Yes | Usually | No |
| Known security issues for each agent version | Yes | Varies | No |
| Delivers configuration | No, use Git with the agent | Yes | Yes |
| Source of truth for configuration | Your Git repository | The control plane | Your Git repository |
| Effect on running agents if it is unavailable | Keep processing logs | Varies | Keep processing logs |

## When Fleet Manager fits

- You run Telemetry Forge Agents on more than one platform and want one list of them.
- You already keep configuration in Git, or want to.
- You want security issues matched to the versions you run.

## When something else fits better

- You need to push configuration from a web interface, or stage changes from one. Fleet Manager does not do this.
- Most of your agents are upstream Fluent Bit. Fleet Manager can list them, but you have to build the integration with the [GraphQL API](../api.md).
- You need alerts when an agent goes offline. Use your monitoring system, alone or alongside Fleet Manager.

## Avoiding lock-in

The Telemetry Forge Agent uses Fluent Bit configuration, and your configuration stays in your own files or Git repository. To stop using Fleet Manager, remove the `telemetryforge` section from the agent's configuration. The pipeline does not change.

Plugins that only the Telemetry Forge Agent provides do not work in upstream Fluent Bit. See [Features](../../agent/features/index.md).
