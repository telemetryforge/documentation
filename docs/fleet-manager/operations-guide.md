# Operations Guide

Day-to-day tasks in the Fleet Manager user interface. To add an agent, see [Connect an Agent](./connect-agents.md).

## Log in

Open <https://manager.telemetryforge.io> and choose a login provider.

![Production login page](../assets/fleet-manager/login-production.png)

Select an organisation in the left sidebar, or create a new one.

## Find agents

Open **Agents**. Search by name, or combine these filters:

| Filter | Use |
| --- | --- |
| Kind, Version | Find agents on an old version. |
| OS, Arch, Distro, Package Type | Find agents on one platform. |
| Status, Last Seen | Find agents that have stopped reporting. |
| Created | Find agents registered recently. |
| Filter by Labels | Match a value, such as `env=production`, or any value of a key. |
| Security Issues | Show only agents with known security issues. |

Filters are stored in the page address, so you can bookmark or share a filtered view. Use **View** to choose columns.

## Inspect an agent

Select an agent's name to see its details, labels, throughput, security issues, pipeline diagram and configuration.

![Agent detail page](../assets/fleet-manager/agent-details-controls.png)

The configuration is the one the agent registered with. See [Details are recorded once](./connect-agents.md#details-are-recorded-once).

## Change labels

For one agent, open it and select **Edit** next to **Labels**. You can add, change and remove labels.

For several agents, tick their rows in the list and select **Apply Labels**. This adds the label, or replaces its value if the key already exists. Other labels stay as they are.

![Bulk actions on the Agents page](../assets/fleet-manager/agents-bulk-controls.png)

![Apply labels dialog](../assets/fleet-manager/agents-apply-labels-dialog.png)

## Remove agents

Select **Delete** on the agent's page, or tick several rows and select **Remove**. You need the Admin role.

Removing an agent deletes its entry and its token. It does not stop the agent, which keeps processing logs but can no longer report. Remove the `telemetryforge` section from its configuration, or [register it again](./connect-agents.md#details-are-recorded-once).

## Manage tokens

Open **Settings**, then **Tokens**. Deleting a token needs the Admin role.

![Registration token in the list](../assets/fleet-manager/tokens-register-agent-token.png)

- Create a separate registration token for each environment.
- Choose a short expiry if you are registering agents in one go.
- Delete tokens you no longer need. Registered agents are not affected.

## Manage members

Open **Settings**, then **Members**. Admins can:

- Select **Invite** to invite someone by email with a [role](./core-concepts.md#members-and-roles).
- Tick members to assign a different role or remove them.

Select **Leave** to leave an organisation yourself. If you are its last member, the organisation is deleted.

## Set up notifications

Fleet Manager notifies you when a security issue that affects your agents is detected or mitigated. It does not send notifications when an agent goes offline.

Notifications always appear under **Settings**, then **Notifications**. To receive them elsewhere, set up on the same page:

1. A channel, which says where to send them: email or a webhook. Email addresses must be verified first, and webhook addresses must use HTTPS.
2. A subscription, which says what to send to that channel. You can limit it by type, severity and agent labels.

For example, a subscription for `HIGH` and `CRITICAL` issues with the label filter `env=production` ignores development agents.

## Review the audit log

Open **AuditLogs** in the left sidebar. Filter by **Action**, such as `CREATE_AGENT`, or by **Resource**, such as `TOKEN`. Select **View metadata** to see the details of an entry.

![Audit log page](../assets/fleet-manager/audit-logs-page.png)

![Audit log entry with metadata](../assets/fleet-manager/audit-logs-metadata-open.png)

Registering an agent is recorded against the person who created the registration token.
