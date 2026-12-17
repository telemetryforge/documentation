# Upgrade, Roll Back and Uninstall

This page covers Linux packages, macOS, Windows, containers and Kubernetes. Release numbers are listed on the [releases page](https://github.com/telemetryforge/agent/releases), and the upstream version of each in [Version Mapping](../version-mapping.md).

??? info "Acronyms used on this page"
    - `EPEL`: Extra Packages for Enterprise Linux
    - `GPG`: GNU Privacy Guard
    - `MSI`: Microsoft Installer
    - `RHEL`: Red Hat Enterprise Linux

## Before you upgrade

1. Read the release notes.
2. Back up `/etc/fluent-bit`.
3. Check your configuration with the new release. The container image is a quick way to do it:

    ```bash
    docker run --rm -v "/etc/fluent-bit:/etc/fluent-bit:ro" \
      ghcr.io/telemetryforge/agent:26.12.3 -c /etc/fluent-bit/fluent-bit.conf --dry-run
    ```

    Read the whole output: a missing parsers file is reported as an error, but the check still exits with code 0.

## Get a package

Packages are at [packages.telemetryforge.io](https://packages.telemetryforge.io/index.html), under `<VERSION>/output/package-<OS>/`. For example, on Debian 12:

```bash
curl -sSfO https://packages.telemetryforge.io/26.12.3/output/package-debian-bookworm/telemetryforge-agent_26.12.3_amd64.deb
```

RPM packages are signed with our [GPG key](../security.md#gpg). Check one before you install it:

```bash
curl -sSf -o gpg.pub https://raw.githubusercontent.com/telemetryforge/agent/refs/heads/main/gpg.pub
sudo rpm --import gpg.pub
rpm -K telemetryforge-agent-26.12.3-1.x86_64.rpm
```

```text
telemetryforge-agent-26.12.3-1.x86_64.rpm: digests signatures OK
```

## Linux packages

On RHEL, Alma Linux and Rocky Linux, releases up to 26.12.3 need the `libgit2` library from EPEL. Enable EPEL first.

On Alma Linux and Rocky Linux:

```bash
sudo dnf install -y epel-release
```

On RHEL 9:

```bash
sudo subscription-manager repos --enable codeready-builder-for-rhel-9-$(arch)-rpms
sudo dnf install -y https://dl.fedoraproject.org/pub/epel/epel-release-latest-9.noarch.rpm
```

For other RHEL versions, follow [Getting started with EPEL](https://docs.fedoraproject.org/en-US/epel/getting-started/).

=== "Debian and Ubuntu"

    Upgrade:

    ```bash
    sudo apt-get install ./telemetryforge-agent_26.12.3_amd64.deb
    ```

    Roll back to an older package:

    ```bash
    sudo apt-get install --allow-downgrades ./telemetryforge-agent_26.12.1_amd64.deb
    ```

    Then restart the service:

    ```bash
    sudo systemctl daemon-reload
    sudo systemctl restart fluent-bit
    ```

    Releases later than 26.12.3 restart a running service by themselves when the package is installed.

=== "RHEL, Alma Linux and Rocky Linux"

    Upgrade:

    ```bash
    sudo dnf upgrade ./telemetryforge-agent-26.12.3-1.x86_64.rpm
    ```

    Roll back to an older package:

    ```bash
    sudo dnf downgrade ./telemetryforge-agent-26.12.1-1.x86_64.rpm
    ```

    Then restart the service. The package does not do it, so the old version keeps running until you do:

    ```bash
    sudo systemctl daemon-reload
    sudo systemctl restart fluent-bit
    ```

Check the version that is running:

```bash
sudo journalctl -u fluent-bit | grep 'version=' | tail -n 1
```

```text
[2026/12/17 00:07:09.530802004] [ info] [telemetryforge agent] version=26.12.3, commit=, pid=330
```

Your configuration files are kept. Files that you changed under `/etc/fluent-bit`, and the files you added, stay as they are.

### Uninstall

Stop the service first. Removing the package leaves a running agent running.

=== "Debian and Ubuntu"

    ```bash
    sudo systemctl disable --now fluent-bit
    sudo apt-get remove telemetryforge-agent
    ```

    `apt-get purge` also deletes the packaged configuration files.

=== "RHEL, Alma Linux and Rocky Linux"

    ```bash
    sudo systemctl disable --now fluent-bit
    sudo dnf remove telemetryforge-agent
    ```

    A packaged configuration file that you changed is saved with the ending `.rpmsave`.

Files that you added are not removed. Delete them if you no longer need them: your files in `/etc/fluent-bit`, `/etc/default/fluent-bit` and `/etc/systemd/system/fluent-bit.service.d`.

## Containers

Change the image tag. Use a full version, not `latest`, so that you know what you are running and can go back.

```bash
docker run --rm ghcr.io/telemetryforge/agent:26.12.1 --version
docker run --rm ghcr.io/telemetryforge/agent:26.12.3 --version
```

```text
Telemetry Forge Agent v26.12.1
Git commit: bd9d4671d51e1d5a0e6da2a07f1bde43c15d4ed1
Telemetry Forge Agent v26.12.3
Git commit: bbf386869beac57c964d1a328f26f8605ac07afe
```

Check the configuration with the new tag, then replace the container. To roll back, start the old tag again. Keep the volumes that hold file positions and buffered data.

## Kubernetes with Helm

With the upstream `fluent-bit` chart:

```bash
helm upgrade --install agent fluent-bit --repo https://fluent.github.io/helm-charts \
  --namespace logging --create-namespace \
  --set image.repository=ghcr.io/telemetryforge/agent --set image.tag=26.12.1
```

Upgrade, keeping your other values:

```bash
helm upgrade agent fluent-bit --repo https://fluent.github.io/helm-charts \
  --namespace logging --reuse-values --set image.tag=26.12.3
```

Roll back to the first revision, and check the image:

```bash
helm rollback agent 1 --namespace logging --wait
kubectl --namespace logging get daemonset agent-fluent-bit \
  -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

```text
ghcr.io/telemetryforge/agent:26.12.1
```

Uninstall with `helm uninstall agent --namespace logging`.

`--reuse-values` also keeps the old chart defaults. If you upgrade the chart at the same time, pass your values file instead. See [Send Kubernetes Logs to OpenSearch](../use-cases/kubernetes-opensearch.md) for a full setup.

## macOS

Install the newer `.pkg` to upgrade, or an older one to roll back:

```bash
sudo installer -pkg telemetryforge-agent-26.12.3-apple.pkg -target /
```

Back up `/usr/local/etc/fluent-bit` first, and check your configuration afterwards. To uninstall:

```bash
sudo launchctl bootout system/io.fluentbit.fluent-bit
sudo rm /Library/LaunchDaemons/fluent-bit.plist /usr/local/bin/fluent-bit
```

## Windows

Run the newer MSI to upgrade. The MSI does not install over a newer version, so to roll back, uninstall first and then run the older MSI. Uninstall from **Settings**, **Apps**, which also removes the service.

Back up `C:\Program Files\telemetryforge-agent\conf` before you do either.

## Limits

- The Linux package steps were run with releases 26.12.1 and 26.12.3 on Debian 12 and Alma Linux 9.
- The macOS and Windows steps are based on the installers and have not been run.
