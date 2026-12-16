# Manage Agent Configuration With Git

Use this guide to change what many agents do by merging a pull request. You get one Git repository with a branch for each environment, checks that run before a change is merged, and agents that load each new commit without a restart.

!!! warning "Known fault: one commit can stop every agent on a branch"
    In released agents, tested on 26.12.3, a committed file whose plugin cannot start stops the agent, and reverting the commit does not bring it back. Run the [check in this guide](#check-every-change) on every change, and read [Recover from a bad commit](#recover-from-a-bad-commit) before you use this in production.

## Problem

You run agents in staging and production. Changing their configuration by hand is slow, the hosts drift apart, and a mistake reaches production without anyone else seeing it.

## Architecture

```text
pull request -> staging branch    -> staging agents
                     |
                pull request
                     v
                production branch -> production agents

agent <- Git relay (holds the credential) <- Git server
agent -> Fleet Manager (status, throughput and labels)
```

Each agent has a small start-up file, `agent.yaml`, and follows one branch using the [`git_config` plugin](../features/git-config-auto-reload.md). The same file is on every host: only the environment variables differ. Agents pull from Git. Fleet Manager does not send them configuration.

## Complete Configuration

### The repository

`fluent-bit.yaml` is the configuration that agents run. Create it on a `production` branch, then create `staging` from that branch.

```yaml
--8<-- "examples/gitops-fleet/config-repo/fluent-bit.yaml"
```

This example makes up its own records and prints them, so that you can see each change. Replace the inputs and outputs with your own.

Branch names are used because `git_config` [follows branches only](../features/git-config-auto-reload.md#ref), not tags or commit hashes. Keep the file identical on both branches and put differences between environments in environment variables, as `${ENVIRONMENT}` does here. A promotion is then a plain merge.

### On each host

```yaml
--8<-- "examples/gitops-fleet/agent.yaml"
```

| Variable | Example | Purpose |
| --- | --- | --- |
| `ENVIRONMENT` | `staging` | Branch to follow, and the value added to each record |
| `GIT_REPO` | `http://git-relay:8080/myorg/fluent-bit-configs.git` | Repository URL |
| `GIT_POLL_INTERVAL` | `60` | Seconds between checks. Always set it. |

The agent does not check the repository at start-up ([agent issue 231](https://github.com/telemetryforge/agent/issues/231)). A new host runs only `agent.yaml` until its first check, one `poll_interval` after it starts, so it collects nothing for that time. If that matters, add a `pipeline` section to `agent.yaml`.

## Credentials

Keep secrets out of the repository: refer to them as environment variables, and set those on each host.

A public repository needs no credential: set `GIT_REPO` to its `https://` URL. For a private repository, `git_config` accepts a credential only in the repository URL, where it [shows in the agent's metrics](../features/git-config-auto-reload.md#private-repositories) and is stored in `config_dir`. Secure Shell (SSH) URLs do not work.

To keep the token away from the agent, run a small relay next to it. The relay adds the credential and connects to your Git server over HTTPS. This one uses NGINX; save it as `git-relay.conf.template`:

```nginx
--8<-- "examples/gitops-fleet/git-relay.conf.template"
```

Create a token that can only read this one repository. Put the settings in `relay.env`, readable only by you:

```text
GIT_UPSTREAM=https://github.com/
GIT_BASIC_AUTH=<base64 of x-access-token:your-token>
```

`GIT_BASIC_AUTH` is the output of this command for your token. The command reads the token without showing it or saving it in your shell history:

```bash
read -rs token && printf 'x-access-token:%s' "$token" | base64 | tr -d '\n'
```

The user name `x-access-token` is for GitHub. Other servers expect their own.

```bash
chmod 600 relay.env
```

Start the relay, then an agent that uses it:

```bash
docker network create fleet
docker run -d --name git-relay --network fleet --env-file relay.env \
  -v "$PWD/git-relay.conf.template:/etc/nginx/templates/default.conf.template:ro" \
  ghcr.io/nginx/nginx-unprivileged:stable-alpine
```

The agent image runs as user ID 9876, so prepare a volume that this user can write to:

```bash
docker volume create git-config
docker run --rm --user 0 --entrypoint chown -v git-config:/state \
  ghcr.io/telemetryforge/agent:26.12.3 9876:9876 /state
```

```bash
docker run -d --name agent --network fleet --restart unless-stopped \
  -e ENVIRONMENT=staging \
  -e GIT_REPO=http://git-relay:8080/myorg/fluent-bit-configs.git \
  -e GIT_POLL_INTERVAL=60 \
  -v "$PWD/agent.yaml:/fluent-bit/etc/agent.yaml:ro" \
  -v git-config:/var/lib/fluent-bit/git-config \
  ghcr.io/telemetryforge/agent:26.12.3 \
  -c /fluent-bit/etc/agent.yaml
```

Traffic between the agent and the relay is not encrypted, and anyone who can reach the relay can read the repository. Keep both on the same host, and do not publish the relay's port.

## Check Every Change

Add this script to the repository as `ci/validate.sh`, and make it executable:

```bash
--8<-- "examples/gitops-fleet/config-repo/ci/validate.sh"
```

It checks two things:

1. The agent can read the file. This finds unknown plugins and options.
2. The agent can start it. A dry run does not start plugins, so it misses problems such as a parser that is not defined.

The second check connects to whatever the configuration names, so give it test values for the addresses of real backends.

Run it on every pull request. For GitHub Actions, add `.github/workflows/validate.yaml`:

```yaml
--8<-- "examples/gitops-fleet/config-repo/.github/workflows/validate.yaml"
```

Protect both branches: require a pull request, a review and this check. Anyone who can push to a branch controls what its agents run and where they send data.

## Change and Promote

1. Open a pull request into `staging`. For example, add this filter at the end of `fluent-bit.yaml`, to drop debug records:

    ```yaml
    --8<-- "examples/gitops-fleet/changes/drop-debug.yaml"
    ```

2. Merge it. Within one `poll_interval`, each staging agent logs the new commit and then confirms that it loaded it:

    ```text
    [ info] [input:git_config:git_config.0] new commit detected: <commit> (previous: <commit>)
    [ info] [reload] successful reload done.
    [ info] [input:git_config:git_config.0] committed reloaded configuration
    ```

3. Check the staging output.
4. Open a pull request from `staging` into `production`, and merge it with a merge commit. A squash or rebase makes the two branches drift apart.

Every agent on a branch loads a new commit within one `poll_interval`. There are no smaller groups within a branch, unless you add more branches.

## Check the Result in Fleet Manager

Use this file in place of `agent.yaml` to register each agent with labels:

```yaml
--8<-- "examples/gitops-fleet/agent-fleet.yaml"
```

It needs three more things, all described in [Connect an Agent](../../fleet-manager/connect-agents.md):

- A registration token, in `FLEET_API_TOKEN`.
- The Transport Layer Security (TLS) [relay](../../fleet-manager/connect-agents.md#2-run-a-tls-relay), named `fleet-relay`, on the same Docker network. Without it, the token leaves the host unencrypted.
- A volume for `session_store_path`, so that the agent keeps its identity.

Set `AGENT_NAME` to a name that is unique to the host. Then, after a promotion:

1. Open **Agents** in Fleet Manager and filter by the label `env=production`.
2. Check that each agent is **Running** and that its throughput looks as you expect.

Fleet Manager does not show which commit an agent is running, and it shows the configuration [as it was at registration](../../fleet-manager/connect-agents.md#details-are-recorded-once). To confirm the commit, use the agent log.

Set labels before an agent first registers. To change them later, [change them in Fleet Manager](../../fleet-manager/operations-guide.md#change-labels).

## Recover From a Bad Commit

Revert the commit on `staging`, then promote the revert like any other change. On GitHub, use **Revert** on the pull request. What the agents do in the meantime depends on the mistake:

| Mistake | What the agent does | To recover |
| --- | --- | --- |
| Unknown plugin or option | Keeps the previous configuration, and tries the new one at every check | Revert the commit |
| The file is missing, or the server cannot be reached | Keeps the previous configuration | Restore the file or the server |
| A plugin cannot start, such as an undefined parser | **Stops**, and stops again on every restart | Revert the commit, then empty `config_dir` |

!!! danger "A plugin that cannot start stops the agent"
    The agent exits, and loads the same saved file again on every start, before it checks Git. Reverting the commit and restarting does not help. Revert the commit, then empty `config_dir` on each affected agent:

    ```bash
    docker rm -f agent
    docker volume rm git-config
    ```

    Then create the volume and start the agent again, as in [Credentials](#credentials). Do not remove the Fleet Manager session volume.

    A fix is planned, but no release has it yet. With the fix, the agent will still stop, and when your service manager or restart policy starts it again it will return to the last configuration that worked, or to `agent.yaml` if there is none. It will not try the failed commit again, even if the cause was temporary: a revert or another new commit is picked up as usual.

A rejected file that uses `llm_tag` or the list options of `dedup` can also [crash the agent](../features/git-config-auto-reload.md#if-a-new-configuration-is-wrong).

## Change Where an Agent Looks

Empty `config_dir` whenever you change `agent.yaml`, then restart the agent.

!!! warning "Otherwise the old settings come back"
    Released agents save the `customs` section in `config_dir` the first time they run, and use the saved copy after each reload. A new `path` is logged, but the old file is loaded ([agent issue 274](https://github.com/telemetryforge/agent/issues/274)). Changes to Fleet Manager settings in `agent.yaml`, such as labels, are saved in the same way. A fix is planned.

One repository with a branch for each environment avoids this in normal use, because `path` never changes and each host keeps its branch.

## Run It

From a clone of the [documentation repository](https://github.com/telemetryforge/documentation):

```bash
./scripts/run-example.sh gitops-fleet
```

The script takes two to three minutes. It starts a password-protected Git server, a relay, and a staging and a production agent. It then commits, promotes, pushes two bad changes, and reports the log levels that each agent sends. It does not use Fleet Manager: it only checks that `agent-fleet.yaml` can be read.

It uses this agent image:

```bash
--8<-- "scripts/run-example.sh:image"
```

## Expected Output

```text
--8<-- "examples/gitops-fleet/expected.txt"
```

The two bad changes are pushed even though the check fails, to show what would happen without it. The `staging agent stopped` lines show the fault described above.

## Tuning

| Setting | Effect |
| --- | --- |
| `poll_interval` | Lower values apply changes sooner, but send more requests to the Git server. Each agent checks on its own schedule. |
| `config_dir` | Keep it on storage that survives a restart. A restarted agent then loads its last configuration, even if the Git server is down. |
| Branches | Add a branch for a smaller group, such as `canary`, and merge `staging`, then `canary`, then `production` |

## Limits

- **A reload restarts every input and output.** Give each `tail` input a `db` file on persistent storage, so that it keeps its position.
- **Any new commit on a branch causes a reload**, even if `fluent-bit.yaml` did not change.
- **The check is not a test of behaviour.** It cannot tell that a filter drops the wrong records. Use staging for that.
- **Rollout, grouping and rollback come from Git**, not Fleet Manager. See what is [planned](../../fleet-manager/index.md#planned).
- **Other files are not copied.** See the [limitations of `git_config`](../features/git-config-auto-reload.md#limitations).
