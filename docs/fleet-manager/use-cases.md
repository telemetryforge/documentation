# Common Use Cases

Each example uses features that are available today. They assume your agents are [connected](./connect-agents.md) and [labelled](./core-concepts.md#labels).

## Organise a mixed fleet

**Problem:** Agents run on Kubernetes, virtual machines and edge devices, and nobody has a complete list.

1. Agree a small set of label keys, such as `env`, `platform` and `region`.
2. Set them in each agent's configuration before it registers:

    ```yaml
    customs:
      - name: telemetryforge
        # api_url, api_token and the other options as usual
        label:
          - env=production
          - platform=edge
          - region=eu-west
    ```

3. For agents that are already registered, filter the list, tick the rows and use **Apply Labels**.
4. Bookmark the filtered views each team needs.

**Result:** One inventory, with a shared link for each part of it.

## Find agents that have stopped reporting

**Problem:** A host is rebuilt or loses its network, and nobody notices that its logs have stopped.

1. Filter **Agents** by **Status: Offline** and `env=production`.
2. Sort by **Last Seen** to separate recent problems from hosts that were retired.
3. Check the host before you act. Offline means only that Fleet Manager has not heard from the agent.
4. Remove agents that no longer exist.

**Limit:** Fleet Manager does not send alerts for offline agents. Alert on missing logs in your logging backend as well.

## Track versions during an upgrade

**Problem:** You need to know which agents still run an old version.

1. Filter **Agents** by **Version** to list the agents on the old version.
2. Narrow the list by label and upgrade one environment at a time with your usual tooling.
3. [Register each upgraded agent again](./connect-agents.md#details-are-recorded-once) so that Fleet Manager records the new version.
4. Repeat until no agents are left on the old version.

**Limit:** Without step 3, an upgraded agent keeps showing its old version. Fleet Manager does not upgrade agents itself.

## Respond to a security issue

**Problem:** A vulnerability is published, and you need to know whether you are affected.

1. [Subscribe](./operations-guide.md#set-up-notifications) to `HIGH` and `CRITICAL` issues for `env=production`.
2. When one arrives, open the issue to see the affected versions and the recommended fix.
3. Select **Security Issues** in the agent list to see which of your agents are affected.
4. Upgrade them, then register them again so that the list is up to date.

**Limit:** Matching uses the version recorded at registration. An agent upgraded since then may be listed when it is no longer affected.

## Check how much data filtering removes

**Problem:** You added filters to cut log volume and want to see their effect.

1. Open an agent and compare **Input** with **Output** under **Metrics**.
2. Compare it with a similar agent that does not have the filters.

**Limit:** Output counts delivered bytes, so failing outputs also lower it. Totals run from registration, so an agent with a long history changes slowly.

## Review who changed what

**Problem:** An agent or token has disappeared, or an auditor asks who can add agents.

1. Open **AuditLogs** and filter by **Resource**: `AGENT`, `TOKEN` or `MEMBER`.
2. Filter by **Action**, such as `BULK_DELETE_AGENTS` or `CREATE_TOKEN`.
3. Select **View metadata** to see what was affected.
4. Compare with **Tokens** and **Members** to confirm who has access now.

**Limit:** This covers changes made in Fleet Manager. For changes to configuration, use your Git history.

## Deliver configuration from Git

**Problem:** You want configuration changes reviewed and applied from one place.

Fleet Manager does not deliver configuration. The agent's [Git Configuration Auto-Reload](../agent/features/git-config-auto-reload.md) plugin does, and the two work together:

```yaml
service:
  flush: 1
  log_level: info

customs:
  - name: telemetryforge
    api_url: http://fleet-relay:8081/graphql
    api_token: ${FLEET_API_TOKEN}
    agent_name: docs-agent-git
    metrics_interval: 30
    session_store_path: /var/lib/fluentbit/telemetryforge
    label:
      - env=production
  - name: git_config
    repo: https://github.com/myorg/fluent-bit-configs.git
    ref: production
    path: fluent-bit.yaml
    config_dir: /var/lib/fluentbit/git-config
    poll_interval: 60

pipeline:
  inputs:
    - name: dummy
      tag: demo.logs
  outputs:
    - name: stdout
      match: demo.logs
```

1. Start each agent with a file like this one. Use a label that matches the branch it follows.
2. Keep the `service` and `pipeline` sections in Git. The agent keeps the `customs` section from its startup file.
3. Change configuration through pull requests. To undo a change, revert the commit.
4. After a change, filter by the label and check that the agents are still **Running**.

Both directories must be writable and survive restarts. In a container, mount one volume at `/var/lib/fluentbit` and prepare it as described in [Start the agent](./connect-agents.md#4-start-the-agent).

**Limit:** Fleet Manager keeps showing the startup configuration, not the one from Git. To confirm which commit an agent is running, check its log or its [Git metrics](../agent/features/git-config-auto-reload.md#metrics).
