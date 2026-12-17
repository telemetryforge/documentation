# Service Configuration

This page is about the agent that a package installs as a service: where it reads its configuration, how to change and check it, and how to restart or reload it. For containers, mount your file and pass it with `-c`, as in [Getting Started](../getting-started.md).

## Where the service reads its configuration

| Platform | Binary | Configuration file | Service |
| -------- | ------ | ------------------ | ------- |
| Linux with systemd | `/opt/telemetryforge-agent/bin/fluent-bit` | `/etc/fluent-bit/fluent-bit.conf` | `fluent-bit` |
| macOS | `/usr/local/bin/fluent-bit` | `/usr/local/etc/fluent-bit/fluent-bit.conf` | `io.fluentbit.fluent-bit` |
| Windows | `C:\Program Files\telemetryforge-agent\bin\fluent-bit.exe` | `C:\Program Files\telemetryforge-agent\conf\fluent-bit.conf` | `fluent-bit` |

The service has the same name as in upstream Fluent Bit.

On Linux, the installed file only collects CPU usage and prints it to the log. Replace it with your own. The package does not start or enable the service:

```bash
sudo systemctl enable --now fluent-bit
```

## Use a YAML file

The installed file uses the classic format, which still works. To use YAML, create `/etc/fluent-bit/fluent-bit.yaml`:

```yaml
service:
  flush: 1
  log_level: info
  hot_reload: on
  http_server: on
  http_listen: 127.0.0.1

pipeline:
  inputs:
    - name: dummy
      tag: demo
      dummy: '{"message": "${GREETING}"}'

  outputs:
    - name: stdout
      match: demo
      format: json_lines
```

Then tell the service to use it:

```bash
sudo systemctl edit fluent-bit
```

Add these lines. The empty `ExecStart=` removes the packaged command.

```ini
[Service]
ExecStart=
ExecStart=/opt/telemetryforge-agent/bin/fluent-bit -c /etc/fluent-bit/fluent-bit.yaml
```

### Environment variables

The service reads variables from `/etc/default/fluent-bit` or `/etc/sysconfig/fluent-bit`, if the file exists. For the example above:

```bash
echo 'GREETING=hello' | sudo tee /etc/default/fluent-bit
```

## Check the configuration

```bash
sudo /opt/telemetryforge-agent/bin/fluent-bit -c /etc/fluent-bit/fluent-bit.yaml --dry-run
```

This reads the file and prints `configuration test is successful`, or the errors and exit code 1. It does not read the service's environment file, so it warns about variables that only the service has.

It does not start the plugins. The `check-configuration` example in the [documentation repository](https://github.com/telemetryforge/documentation) shows the difference:

```bash
./scripts/run-example.sh check-configuration
```

```text
--8<-- "examples/check-configuration/expected.txt"
```

The parser error appears only when the agent starts, and the agent keeps running. Read the log after every change.

## Restart

```bash
sudo systemctl restart fluent-bit
sudo journalctl -u fluent-bit -n 20 --no-pager
```

With the example above, the log ends with records such as:

```text
{"date":1797465992.491889,"message":"hello"}
{"date":1797465993.491871,"message":"hello"}
```

If the file has an error, the agent exits and systemd tries again every 5 seconds. `systemctl status fluent-bit` then shows `activating (auto-restart)`.

On macOS:

```bash
sudo launchctl kickstart -k system/io.fluentbit.fluent-bit
```

On Windows, in PowerShell:

```powershell
Restart-Service fluent-bit
```

## Reload without a restart

A reload keeps the same process. It needs `hot_reload: on` in the `service` section.

```bash
sudo systemctl reload fluent-bit
```

The log shows `[reload] successful reload done.` With `http_server` on, you can also count reloads:

```bash
curl -s http://127.0.0.1:2020/api/v2/reload
```

```text
{"hot_reload_count":1}
```

If the new file has a mistake such as an unknown plugin, the agent keeps the old configuration and logs:

```text
[error] [config] section 'stdot' tried to instance a plugin name that doesn't exist
[error] [reload] reloaded config format is invalid. Reloading is halted
```

`systemctl reload` still succeeds in that case, so check the log. Without `hot_reload`, the log shows `[reload] hot reloading is not enabled`.

To take configuration from a Git repository instead, see [Git Configuration Auto-Reload](../features/git-config-auto-reload.md).

## Limits

- The Linux steps were checked on Debian 12. The paths for macOS and Windows come from the installers.
- A file that loads but has a plugin that cannot start can stop the agent during a reload. Test the change on one host first.
