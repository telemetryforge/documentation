# Troubleshooting

Find your symptom below. The log messages are from the agent itself.

??? info "Acronyms used on this page"
    - `HTTP`: Hypertext Transfer Protocol
    - `UBI`: Universal Base Image

## First checks

Read the log:

```bash
sudo journalctl -u fluent-bit -n 50 --no-pager   # Linux service
docker logs <container>                          # Container
kubectl logs daemonset/<name>                    # Kubernetes
```

Check the file and the version:

```bash
/opt/telemetryforge-agent/bin/fluent-bit -c /etc/fluent-bit/fluent-bit.conf --dry-run
/opt/telemetryforge-agent/bin/fluent-bit --version
```

In containers, the binary is `/fluent-bit/bin/fluent-bit`.

For more detail, set `log_level: debug` in the `service` section.

## See what the agent is doing

Turn on the HTTP server, limited to the local host:

```yaml
service:
  http_server: on
  http_listen: 127.0.0.1
```

```bash
curl -s http://127.0.0.1:2020/api/v1/metrics
```

```text
{"input":{"dummy.0":{"records":5,"bytes":180}},"filter":{},"output":{"null.0":{"proc_records":4,"proc_bytes":144,"errors":0,"retries":0,"retries_failed":0,"dropped_records":0,"retried_records":0}}}
```

If `records` does not rise, look at the input. If `proc_records` does not rise, look at routing and the output.

## The agent does not start

### `tried to instance a plugin name that doesn't exist`

```text
[error] [config] section 'stdot' tried to instance a plugin name that doesn't exist
[error] configuration file contains errors, aborting.
```

The name is misspelt, or the agent does not include that plugin. Run `fluent-bit --help` to list the plugins. See [plugins that the agent leaves out](./migrate-from-fluent-bit.md#plugins-that-the-agent-leaves-out).

### `could not bind address`

```text
[error] [downstream] could not bind address 0.0.0.0:24224. Aborting
[error] [engine] input initialization failed
```

Another program, or another input in your file, already uses the port. Change `port`, or stop the other program. On Linux, `sudo ss -ltnp | grep 24224` shows it.

### `--dry-run` crashes after it succeeds

In 26.12.3 and earlier, a file that uses `llm_tag`, the list options of `dedup`, or the `sampling` processor can end with `free(): invalid pointer` after the test, with exit code 127. Look for `configuration test is successful` in the output.

## No logs arrive

### `cannot open`

```text
[error] [/source/plugins/in_tail/tail_file.c:1164 errno=13] Permission denied
[error] [input:tail:tail.0] cannot open /w/secret.log
```

The agent's user cannot read the file. The UBI image runs as user ID 9876, so give that user or one of its groups read access, or add `--user 0`. See [Kubernetes log file access](../use-cases/kubernetes-opensearch.md).

If the user cannot list the directory, there may be no message at all. With `log_level: debug`, look for:

```text
[debug] [input:tail:tail.0] 0 new files found on path '/var/log/app/*.log'
```

Check the path and the permissions of each directory in it. In a container, check that the directory is mounted.

### Only new lines are sent

`tail` starts at the end of a file it has not seen before. Set `read_from_head: true` to read the whole file.

### The agent runs, but the output stays silent

Check that the output's `match` covers the tag of the input. A record that no output matches is discarded without a message. For example, `match: application.*` does not cover the tag `app.log`.

### `parser '...' is not registered`

```text
[error] [input:tail:tail.0] parser 'not_defined' is not registered
```

The agent keeps running and sends unparsed lines. Define the parser under `parsers`, or load the file that defines it with `parsers_file`.

## The output fails

### `no upstream connections available`

```text
[error] [output:http:http.0] no upstream connections available to 127.0.0.1:9
[ warn] [engine] failed to flush chunk '1-1797466386.491805483.flb', retry in 9 seconds: task_id=0, input=dummy.0 > output=http.0 (out_id=0)
```

The agent cannot connect to the destination. Check `host`, `port`, `tls` and any firewall. In a container, `127.0.0.1` is the container itself.

The agent retries. After `retry_limit` attempts, 1 by default, it drops the data. See [Survive a Backend Outage](../use-cases/high-availability.md).

### `paused (mem buf overlimit`

```text
[ warn] [input] dummy.0 paused (mem buf overlimit - event of size 36B exceeded limit 1000 to 1008B)
```

The input holds more data than `mem_buf_limit` allows, usually because an output is slow or failing. Fix the output first. To keep accepting data, use filesystem buffering, as in [Survive a Backend Outage](../use-cases/high-availability.md).

## Configuration changes have no effect

- A package upgrade does not always restart the service. See [Upgrade](./upgrade.md).
- The service may read another file. Run `systemctl cat fluent-bit` and look at `ExecStart`.
- A reload needs `hot_reload: on`. See [Service Configuration](./service-configuration.md#reload-without-a-restart).
- For Git-based configuration, see [its troubleshooting section](../features/git-config-auto-reload.md#troubleshooting).

## Ask for help

Make a support report from your configuration:

```bash
/opt/telemetryforge-agent/bin/fluent-bit -c /etc/fluent-bit/fluent-bit.yaml --sosreport
```

The report lists the version, operating system, plugins and your settings. The agent prints the report and exits. Remove passwords and tokens before you send it to <info@telemetryforge.io>.
