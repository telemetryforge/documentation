# Git Configuration Auto-Reload

The `git_config` custom plugin keeps an agent's configuration in step with a Git repository. It checks a branch at a regular interval and, when there is a new commit, reloads the agent with the configuration file from that commit. The agent process is not restarted.

## Quick example

The agent starts with a small bootstrap configuration that says where the real one is:

```yaml
service:
  flush: 1
  log_level: info
  # Only needed to read the metrics
  http_server: on

customs:
  - name: git_config
    repo: https://github.com/myorg/fluent-bit-configs.git
    ref: main
    path: fluent-bit.yaml
    config_dir: /tmp/fluentbit-git
    poll_interval: 60
```

Change `repo`, `ref` and `path` to your own repository. The file at `path` is a normal Fluent Bit YAML configuration, with its own `service` and `pipeline` sections. It does not need a `customs` section, because the plugin adds the one from the bootstrap file.

There is no check at start-up. The first one happens after `poll_interval`, so with the configuration above the agent runs the bootstrap configuration for its first 60 seconds. If you need logs to be collected during that time, add a `pipeline` section to the bootstrap file.

When the first commit is loaded, the log shows:

```text
[ info] [input:git_config:git_config.0] new commit detected: d4ae6b0 (previous: (none))
[ info] [reload] successful reload done.
[ info] [input:git_config:git_config.0] committed reloaded configuration
```

## Configuration options

| Parameter | Type | Required | Default | Description |
| --------- | ---- | -------- | ------- | ----------- |
| `repo` | String | Yes | - | Repository URL: `https://`, `http://` or `file://` |
| `ref` | String | No | `main` | Branch name |
| `path` | String | Yes | - | Path to the YAML configuration file, from the repository root |
| `config_dir` | String | No | `/tmp/fluentbit-git`, or `C:\ProgramData\fluentbit-git` on Windows | Local directory for the clone and the plugin's state |
| `poll_interval` | Integer | No | `60` | Seconds between checks |

### `ref`

Only branch names work. With a tag or a commit SHA, every check fails with `failed to get remote SHA` and no configuration is loaded.

To control when a change reaches an environment, use one branch per environment, such as `staging` and `production`, and merge between them. To go back to an earlier configuration, revert the commit on the branch.

### `config_dir`

The directory is created if it does not exist, and the agent user must be able to write to it. The container image based on Universal Base Image (UBI) runs as user ID 9876, which cannot write to `/var/lib`. Mount a volume that this user can write to if you want the state to outlive the container.

`/tmp` may be cleared when the host restarts. Use a permanent directory in production.

If you change `path` in the bootstrap file and restart the agent, the newly configured file is loaded.

!!! warning "Use a new `config_dir` for each change up to and including 26.12.3"
    These releases save the plugin settings in `config_dir` the first time they run, and use the saved copy after every reload. Later changes to `repo`, `ref`, `path` or `poll_interval` in the bootstrap file are then ignored. To change them, point `config_dir` at a new, empty directory and restart the agent.

## One configuration for each environment

Give each environment its own branch, and set the interval to suit:

```yaml
service:
  flush: 1
  log_level: info
  http_server: on

customs:
  - name: git_config
    repo: https://github.com/myorg/fluent-bit-configs.git
    ref: production
    path: fluent-bit.yaml
    config_dir: /var/lib/fluent-bit/git-config
    poll_interval: 300
```

You can also use one branch with a file for each operating system. See [GitOps multi-platform example](environment-variables.md#gitops-multi-platform-example).

## Private repositories

Put an access token in the URL:

```yaml
customs:
  - name: git_config
    repo: https://x-access-token:${GIT_TOKEN}@github.com/myorg/private-repo.git
    ref: main
    path: fluent-bit.yaml
```

Set `GIT_TOKEN` in the agent's environment so that the token is not stored in the bootstrap file. Use a token that can only read this one repository. The clone in `config_dir` still contains the token.

!!! danger "The token is visible in the metrics"
    The `fluentbit_git_config_info` metric shows the full repository URL, including the token, in its `repo` label. The HTTP server has no authentication, so anyone who can reach its port can read the token.

    If you use a token, set `http_listen: 127.0.0.1` or leave `http_server` off, and drop this metric before you send metrics anywhere. The token is masked in the agent log.

Secure Shell (SSH) URLs, such as `git@github.com:myorg/private-repo.git`, do not work at present. The agent does not offer a key to the server, so every check fails with `failed to get remote SHA`.

## How it works

At each interval the plugin compares the latest commit on the branch with the commit it last loaded. If they differ, it:

1. Clones the repository, or fetches the latest changes
2. Saves the file at `path` in `config_dir`, with the `customs` section from the bootstrap file added
3. Starts a hot reload, using the `SIGHUP` signal, or `CTRL_BREAK` on Windows
4. At the next interval, records the new configuration as the current one

Any new commit on the branch causes a reload, even if the file at `path` did not change.

### After a restart

The agent starts with the bootstrap configuration again. After one `poll_interval`, it loads the last configuration it saved, and then checks for new commits as usual. This second step does not need the repository to be available.

### If a new configuration is wrong

| Problem | What happens |
| ------- | ------------ |
| The file has an error that is found when it is read, such as an unknown plugin or option | The agent keeps running the previous configuration, and tries the new one again at every interval until you push a fix |
| The same error, in a file that uses `llm_tag` or the list options of `dedup` | **The agent crashes.** See the warning below. |
| The file can be read, but a plugin cannot start, for example because a parser is missing | **The agent stops** |
| The agent restarts while the latest commit has an unknown plugin or option | The agent runs the bootstrap configuration until you push a fix |
| The file at `path` is missing | The agent logs `failed to extract config file`, keeps running the previous configuration and tries again at every interval |
| The repository cannot be reached | The agent logs `failed to get remote SHA`, keeps running the previous configuration and tries again at every interval |

!!! danger "A bad commit can stop every agent that follows the branch"
    If the new file has an error and also uses the [`llm_tag`](llm-tagging.md) filter, or [`dedup`](record-deduplication.md#ignoring-fields) with `ignore_fields` or `ignore_regexes` as a list, the agent crashes with `free(): invalid pointer` and does not keep the previous configuration. We confirmed this on 26.12.3.

    The agent loads the same file again after a restart, so it crashes again after one `poll_interval`. To recover, push a fix and restart the agent with an empty `config_dir`.

    Try each change on a test branch, with an agent that you can afford to lose, before you merge it to a production branch.

Check each change before you merge it, for example in continuous integration (CI):

```bash
docker run --rm -v "$PWD:/config:ro" \
  ghcr.io/telemetryforge/agent:26.12.3 -c /config/fluent-bit.yaml --dry-run
```

This prints `configuration test is successful` and exits with code 0 if the file can be read. Two limits apply:

- It does not start the plugins, so it does not find problems such as a missing parser.
- In 26.12.3, it crashes after the test if the file uses `llm_tag` or the list options of `dedup`. The message is still correct, but the exit code is 127 even for a valid file. For these files, check for the message and not the exit code.

## Metrics

Metrics need `http_server: on` in the configuration that is running, so add it to the file in your repository too. They are available only from the version 2 endpoint:

```bash
curl -s http://localhost:2020/api/v2/metrics/prometheus | grep fluentbit_git_config
```

| Metric | Type | Labels | Description |
| ------ | ---- | ------ | ----------- |
| `fluentbit_git_config_last_poll_timestamp_seconds` | Gauge | `name` | Time of the last successful check |
| `fluentbit_git_config_last_reload_timestamp_seconds` | Gauge | `name` | Time of the last reload attempt |
| `fluentbit_git_config_poll_errors_total` | Counter | `name` | Failed checks |
| `fluentbit_git_config_sync_errors_total` | Counter | `name` | Failed clones or fetches |
| `fluentbit_git_config_info` | Gauge | `sha`, `repo` | Commit that was current when the plugin started, and the repository URL |

Example output:

```text
fluentbit_git_config_poll_errors_total{name="git_config.1"} 2
fluentbit_git_config_last_poll_timestamp_seconds{name="git_config.1"} 1797432323
```

Keep these points in mind:

- All of these metrics start again after each reload. After a successful reload, `last_reload_timestamp_seconds` is missing. If you can see it, the last attempt failed.
- The error counters appear only after the first error.
- An invalid or missing configuration file does not increase either error counter.
- `info` appears only after the agent has restarted with a saved configuration, and is not updated when a later commit is loaded.

### Alerts

For Prometheus, with the default `poll_interval` of 60 seconds:

```yaml
groups:
  - name: fluent_bit_git_config
    rules:
      - alert: GitConfigStale
        expr: (time() - fluentbit_git_config_last_poll_timestamp_seconds) > 300
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Git configuration checks are failing"
          description: "No successful check in the last 5 minutes for {{ $labels.name }}"

      - alert: GitConfigReloadFailed
        expr: fluentbit_git_config_last_reload_timestamp_seconds > 0
        for: 5m
        labels:
          severity: critical
        annotations:
          summary: "The latest Git configuration was not loaded"
          description: "Reloads are failing for {{ $labels.name }}. Check the agent log."
```

## Troubleshooting

Set `log_level: debug` in the `service` section to log each check.

### `failed to get remote SHA`

- Check that `ref` is a branch and not a tag or commit SHA.
- Check that `repo` is not an SSH URL.
- Check the URL and token from the same host:

    ```bash
    git ls-remote https://github.com/myorg/fluent-bit-configs.git refs/heads/main
    ```

### `failed to extract config file`

Check that the file at `path` exists on the branch. If you changed `path` or `ref` recently on 26.12.3 or earlier, use a new `config_dir`.

### `failed to create config_dir`

Check that the agent user can write to the parent directory.

### `Reloading is halted`

The new configuration has an error. The line above it in the log gives the cause. Test the file with `--dry-run`.

## Security considerations

- Protect the branch. Anyone who can push to it controls what the agent runs and where it sends data.
- Limit access to `config_dir`. If `repo` contains a token, the clone in `config_dir` stores it in plain text, even when it comes from an environment variable.
- Keep secrets for outputs in environment variables, and not in the repository.

## Limitations

- Use one `git_config` instance per agent. Each reload replaces the whole configuration with one file from the repository.
- The file must be YAML.
- Files that the configuration refers to, such as parsers or Lua scripts, are not copied next to it. Use absolute paths to files that already exist on the host, or put the content in the same file.
- Git submodules are not fetched.

## See also

- [Fluent Bit hot reload](https://docs.fluentbit.io/manual/administration/hot-reload)
- [Fluent Bit monitoring](https://docs.fluentbit.io/manual/administration/monitoring)
