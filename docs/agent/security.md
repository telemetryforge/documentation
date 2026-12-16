# Security information

We provide an agent with the following security and compliance considerations:

- 24-month LTS support
- Security updates monthly, or as needed
- Weekly builds from the main branch
- Backports of critical fixes from OSS or source updates will be done as required
- Weekly security scans of our images
- Fully triaged CVE information via VEX endpoint and webpage
- Opt-in [FIPS mode](#fips-mode), in releases later than 26.12.3
- Integration and regression testing
- Hardened container images

??? info "Acronyms used on this page"
    - `ASLR`: Address Space Layout Randomisation
    - `CI`: Continuous Integration
    - `CVE`: Common Vulnerabilities and Exposures
    - `DLP`: Data Loss Prevention
    - `FIPS`: Federal Information Processing Standards
    - `GOT/PLT`: Global Offset Table / Procedure Linkage Table
    - `GPG`: GNU Privacy Guard
    - `HTTP`: Hypertext Transfer Protocol
    - `LTS`: Long-Term Support
    - `NX`: No-eXecute
    - `OSS`: Open Source Software
    - `PIE`: Position Independent Executable
    - `RELRO`: Relocation Read-Only
    - `SBOM`: Software Bill of Materials
    - `SQL`: Structured Query Language
    - `UBI`: Universal Base Image
    - `VEX`: Vulnerability Exploitability eXchange
    - `WASM`: WebAssembly

## Cosign

All images are signed with Cosign using both the keyless approach with Fulcio and a dedicated Cosign private key (from 25.10.3) integrated into Github Actions directly: <https://github.com/telemetryforge/agent/blob/main/.github/workflows/call-build-containers.yaml>

The public key is available here: <https://raw.githubusercontent.com/telemetryforge/agent/refs/heads/main/cosign.pub>

```text
-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAE9ksLCy9rhu8BXj7fSYRczjaI+G2K
C7z4JI247+HFGdcJSNh9mSV3ZnlvH44fgqISireDyi8d0WVMf9oZhOHV6Q==
-----END PUBLIC KEY-----
```

To verify follow the instructions provided by Cosign: <https://docs.sigstore.dev/cosign/verifying/verify/>

## GPG

All Linux packages should be GPG-signed using the following [key](https://raw.githubusercontent.com/telemetryforge/agent/refs/heads/main/gpg.pub):

```text
-----BEGIN PGP PUBLIC KEY BLOCK-----

mDMEaSmJyBYJKwYBBAHaRw8BAQdA49lnSs+5DCnHIelZ+tO0o++/XTtJ4WLAcdKJ
AuTe0Za0GUZsdWVudERvIDxpbmZvQGZsdWVudC5kbz6ImQQTFgoAQRYhBH1kJTNw
on+ay1bJRnPLZuBWY2diBQJpKYnIAhsDBQkFo5qABQsJCAcCAiICBhUKCQgLAgQW
AgMBAh4HAheAAAoJEHPLZuBWY2diDyMBAKN68HcG0W3/I1Pyfpe5QF6vB+AJ7MzU
rX2g1aO+ZKvjAP0RCtRO6/ekjJz7goM7Qf8HXMo9LMy5uibbVfvbpd8eArg4BGkp
icgSCisGAQQBl1UBBQEBB0Cd6zD8Ah9Wq6BRu6mWddUm/1kvrc4G1rLsx3cpfovG
LAMBCAeIfgQYFgoAJhYhBH1kJTNwon+ay1bJRnPLZuBWY2diBQJpKYnIAhsMBQkF
o5qAAAoJEHPLZuBWY2diCT0BAPuC/5xN4aekvoJkrHxViQx322cCBygXtm1BaKA0
ctVJAQD3kxej3zpHqNnpq+pIuCbU3hGa9aTslQxVDT15bMenDg==
=VZR0
-----END PGP PUBLIC KEY BLOCK-----
```

The fingerprint looks like this:

```text
pub   ed25519 2025-11-28 [SC] [expires: 2028-11-27]
      7D64 2533 70A2 7F9A CB56  C946 73CB 66E0 5663 6762
uid           [ultimate] FluentDo <info@fluent.do>
sub   cv25519 2025-11-28 [E] [expires: 2028-11-27]
```

Note: FluentDo was the original name before rebranding as Telemetry Forge.

In addition we generate `sha256` checksums for all packages and sign those files as well for all targets.

This information is for releases `v25.12` and `v25.10.8` onwards, for earlier releases please contact us.

## CVEs

We triage and resolve all CVEs reported against the Agent (and to some degree OSS too), please see [this page](./security/cves.md).

We publish the results as a [web page](./security/triaged.md) and as a [VEX feed](./security/vex.json), a file that your scanner can read.

### Use the VEX feed with your scanner

With the feed, your scanner leaves out the CVEs that we have marked as not affecting the image or as fixed. It still lists the CVEs that do affect the image, and those we are still investigating.

The feed covers these images:

- `ghcr.io/telemetryforge/agent`, including the `-slim` tags
- `fluent/fluent-bit` and `ghcr.io/fluent/fluent-bit`

Download the feed before each scan, because we update it as we triage new CVEs:

```shell
curl -sSfLO https://docs.telemetryforge.io/agent/security/vex.json
trivy image fluent/fluent-bit:4.0.9 --vex vex.json
grype fluent/fluent-bit:4.0.9 --vex vex.json
```

Then give it to your scanner:

=== "Grype"

    ```shell
    grype ghcr.io/telemetryforge/agent:26.12.3-slim --vex vex.json
    ```

    To also list the CVEs that the feed hides, add `--show-suppressed`.

=== "Trivy"

    ```shell
    trivy image --vex vex.json ghcr.io/telemetryforge/agent:26.12.3-slim
    ```

    To also list the CVEs that the feed hides, with our reason for each, add `--show-suppressed`.

=== "Docker Scout"

    ```shell
    docker scout cves \
      --vex-location vex.json \
      --vex-author info@telemetryforge.io \
      ghcr.io/telemetryforge/agent:26.12.3-slim
    ```

    You need `--vex-author`, because Docker Scout ignores feeds from authors it does not know.

    Docker Scout does not apply the feed to Docker Hub images that you scan with the `registry://` prefix.

If you copy an image to your own registry, Grype and Trivy still apply the feed as long as the last part of the image name stays the same, for example `registry.example.com/mirror/agent`. Docker Scout applies it only to the original image names.

## Build and binary security

### Security Hardening Features

- SBOM with pinned dependency versions and checksums.
- Official builds are all signed via Sigstore and GPG keys.
- Unit tests run with AddressSanitizer and UndefinedBehaviorSanitizer in CI.

### Network interfaces

The agent's own HTTP server, used for metrics and health checks, is off unless your configuration sets `http_server: on`. Inputs that listen on the network, such as `http` or `forward`, run only if you configure them.

When the HTTP server is on, it listens on all interfaces (`0.0.0.0`) and has no authentication. To limit it to the local host:

```yaml
service:
  http_server: on
  http_listen: 127.0.0.1
  http_port: 2020
```

In a container or Kubernetes, use a network policy instead if another host needs to read the metrics.

The container images include a sample Kubernetes configuration, `/fluent-bit/etc/fluent-bit.yaml`, that turns the HTTP server on. The images do not use this file unless you select it.

### FIPS mode

FIPS mode is off by default, and needs a release later than 26.12.3. To turn it on:

```yaml
service:
  security.fips_mode: on
```

The agent then uses only the OpenSSL FIPS provider for cryptography. If that provider cannot be loaded, the agent stops with an error. FIPS mode needs OpenSSL 3.0 or later with the FIPS provider installed. The UBI image includes a provider, but the `-slim` image does not.

!!! warning "Check the start-up log"
    Releases up to and including 26.12.3 ignore this setting without an error. FIPS mode is active only if the log shows `[fips] OpenSSL FIPS mode enabled`.

FIPS mode on its own does not make a deployment compliant. Check that the OpenSSL provider you use has a validation certificate that covers your platform.

### Compiler Security Flags (Enabled by Default)

All release builds are compiled with comprehensive security hardening:

- **Stack Protector Strong** (`-fstack-protector-strong`) - Enhanced buffer overflow detection
- **Buffer Size Protection** (`--param ssp-buffer-size=4`) - Protects buffers ≥4 bytes
- **FORTIFY_SOURCE Level 2** (`-D_FORTIFY_SOURCE=2`) - Runtime bounds checking
- **Integer Overflow Trapping** (`-ftrapv`) - Traps signed integer overflow

The agent binary in the `-slim` image is also a Position Independent Executable (PIE), so its code is loaded at a random address. The binary in the UBI image is not.

### Linker Security (Linux)

- **Full RELRO** (`-Wl,-z,relro,-z,now`) - GOT/PLT protection
- **Non-Executable Stack** (`-Wl,-z,noexecstack`) - Prevents stack execution (NX bit)

### Attack Surface Reduction

To minimise attack surface and binary size, the following 18 plugins, which upstream Fluent Bit enables, are **disabled by default**:

#### Disabled Input Plugins (9 total)

- `FLB_IN_CALYPTIA_FLEET` - Calyptia fleet management (vendor-specific)
- `FLB_IN_DOCKER` - Docker container metrics
- `FLB_IN_DOCKER_EVENTS` - Docker events monitoring
- `FLB_IN_EXEC_WASI` - WebAssembly System Interface executor
- `FLB_IN_MQTT` - MQTT broker input
- `FLB_IN_NETIF` - Network interface statistics
- `FLB_IN_NGINX_EXPORTER_METRICS` - Nginx metrics exporter
- `FLB_IN_SERIAL` - Serial port input
- `FLB_IN_THERMAL` - Thermal sensors monitoring

#### Disabled Filter Plugins (5 total)

- `FLB_FILTER_ALTER_SIZE` - Record size alteration
- `FLB_FILTER_CHECKLIST` - Checklist validation
- `FLB_FILTER_GEOIP2` - GeoIP2 location enrichment (includes MaxMind database)
- `FLB_FILTER_NIGHTFALL` - Nightfall DLP scanning (vendor-specific)
- `FLB_FILTER_WASM` - WebAssembly filter

#### Disabled Output Plugins (4 total)

- `FLB_OUT_CALYPTIA` - Calyptia monitoring (vendor-specific)
- `FLB_OUT_LOGDNA` - LogDNA/Mezmo service (vendor-specific)
- `FLB_OUT_TD` - Treasure Data (vendor-specific)
- `FLB_OUT_VIVO_EXPORTER` - Vivo exporter (vendor-specific)

### Additional Disabled Features

- `FLB_STREAM_PROCESSOR` - SQL stream processing (reduces complexity)
- WebAssembly runtime support
- `FLB_ZIG` - Zig language integration
- `FLB_PROXY_GO` - Go plugin support
- `FLB_SHARED_LIB` - Shared library build (static preferred)
- `FLB_EXAMPLES` - Example binaries
- Debug chunk tracing

The `-slim` image also leaves out the `exec` input plugin, because the image has no shell.

