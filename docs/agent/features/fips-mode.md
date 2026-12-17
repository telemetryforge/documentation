# FIPS Mode

In Federal Information Processing Standards (FIPS) mode, the agent uses only the OpenSSL FIPS provider for cryptography, including Transport Layer Security (TLS) connections. It is off by default.

FIPS mode needs a release later than 26.12.3. Releases up to 26.12.3 ignore the setting without any message, so check the log as shown below.

??? info "Acronyms used on this page"
    - `FIPS`: Federal Information Processing Standards
    - `TLS`: Transport Layer Security
    - `UBI`: Universal Base Image

## Requirements

FIPS mode needs OpenSSL 3.0 or later with the FIPS provider installed.

| Where the agent runs | FIPS provider |
| -------------------- | ------------- |
| Container image based on UBI | Included |
| `-slim` container image | Not included |
| Linux package | Uses the OpenSSL of the host. Install the FIPS provider from your operating system vendor. |

## Turn it on

In the configuration file:

```yaml
service:
  security.fips_mode: on
```

Or on the command line, with `--enable-fips`.

If the provider cannot be loaded, the agent stops at start-up. It does not fall back to other cryptography. `--dry-run` loads the provider too, so you can use it to check a host before you restart the service.

## Run it and check

Save this as `fips.yaml`:

```yaml
service:
  flush: 1
  security.fips_mode: on

pipeline:
  inputs:
    - name: dummy
      samples: 1

  outputs:
    - name: stdout
      match: "*"
```

Run it with the UBI image, using a release later than 26.12.3 for `<VERSION>`:

```bash
docker run --rm -v "$PWD/fips.yaml:/fips.yaml:ro" \
  ghcr.io/telemetryforge/agent:<VERSION> -c /fips.yaml
```

FIPS mode is active only if the log shows this line:

```text
[2026/12/17 00:16:22.046] [ info] [fips] OpenSSL FIPS mode enabled
[2026/12/17 00:16:22.055] [ info] [telemetryforge agent] version=26.12.4, commit=7ec7623294, pid=1
[2026/12/17 00:16:22.057] [ info] [output:stdout:stdout.0] worker #0 started
[0] dummy.0: [[1797466582.495416810, {}], {"message"=>"dummy"}]
```

If the provider cannot be loaded, the log shows:

```text
[error] [fips] failed to load OpenSSL FIPS provider
[error] [fips] OpenSSL error: error:12800067:DSO support routines::could not load the shared library
```

To see the provider and its version in the UBI image:

```bash
docker run --rm --entrypoint openssl ghcr.io/telemetryforge/agent:26.12.3 \
  list -providers -provider fips
```

```text
Providers:
  default
    name: OpenSSL Default Provider
    version: 3.5.10
    status: active
  fips
    name: Red Hat Enterprise Linux 9 - OpenSSL FIPS Provider
    version: 3.0.7-cda111b5812c30d4
    status: active
```

## Limits

- FIPS mode on its own does not make a deployment compliant. Check that the provider you use has a validation certificate that covers your platform.
- It cannot be turned on or off by a hot reload. Restart the agent.
