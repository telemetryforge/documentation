# Telemetry Forge Agent Documentation

![Telemetry Forge Agent card](../assets/cards/agent-card.svg){ .product-hero-image }

## What is our Agent?

The Telemetry Forge Agent is an **enterprise-hardened distribution of Fluent Bit**, maintained by core open source software (OSS) maintainers. It adds security hardening, extra features and commercial support to the open source version.

- [Getting Started](./getting-started.md) - Install and run a minimal pipeline with our agent

### Key Differentiators

- ✅ **Security-hardened by default** - FORTIFY_SOURCE, stack protection, and fewer plugins built in
- ✅ **24-month long-term support (LTS)** - Two LTS releases each year, with security patches and critical bug fixes
- ✅ **Smaller image available** - The `-slim` image is [38% smaller than the matching upstream image](./build-optimisations.md#image-size)
- ✅ **Enterprise features** - Deduplication, sampling, artificial intelligence (AI) routing and Git-based configuration
- ✅ **Fully supported** - Direct access to core Fluent Bit maintainers

### Main features

These features are added by our agent:

- [Log deduplication at source](./features/record-deduplication.md)
- [Log sampling processor](./features/log-sampling.md)
- [Git configuration auto-reload](./features/git-config-auto-reload.md)
- [AI-based filtering and routing](./features/llm-tagging.md)
- [Connection to Fleet Manager](../fleet-manager/connect-agents.md), through the `telemetryforge` plugin

Standard Fluent Bit features are included too, such as [tail sampling for traces](./features/tail-sampling.md), filesystem buffering and the [`type_converter` filter](./features/type-converter.md).

## Documentation

- [Getting Started](./getting-started.md) - Install and run a minimal pipeline with our agent
- [Environment Variables](./features/environment-variables.md) - Runtime variables available in Fluent Bit config interpolation
- [Supported Platforms](./supported-platforms.md) - Verified operating system (OS) and architecture support
- [Version Mapping](./version-mapping.md) - Agent to OSS Fluent Bit version alignment
- [Security](./security.md) - Hardening features and Common Vulnerabilities and Exposures (CVE) management
- [Service Configuration](./operations/service-configuration.md) - Change, check and restart the installed agent
- [Upgrade, Roll Back and Uninstall](./operations/upgrade.md) - Move between releases
- [Troubleshooting](./operations/troubleshooting.md) - Common symptoms and fixes
- [Migrating from Fluent Bit](./operations/migrate-from-fluent-bit.md) - Move from the upstream agent
- [OSS Fluent Bit Docs](https://docs.fluentbit.io) - Core documentation reference

## Enterprise Features

Full support for both latest upstream and long term support to give you stable deployments over years.

Available directly via [Red Hat catalogue](https://catalog.redhat.com/software/container-stacks/detail/68cfeb03e65464ef8fd4d608).

### Data reduction

- **[Log deduplication](./features/record-deduplication.md)** - Remove repeated log records at the source
- **[Log sampling](./features/log-sampling.md)** - Limit how many records are sent in a period

### Configuration Management

- **[Git Configuration Auto-Reload](./features/git-config-auto-reload.md)** - Reload the configuration when a Git branch changes

### Data Processing

- **[AI-based filtering and routing](./features/llm-tagging.md)** - Route records with plain-language rules

### Enterprise Hardening

- **Reduced attack surface** - [19 plugins that upstream enables are left out](./security.md#attack-surface-reduction)
- **HTTP server off by default** - The monitoring server runs only if you [turn it on](./security.md#network-interfaces)
- **Federal Information Processing Standards (FIPS)** - [Opt-in FIPS mode](./features/fips-mode.md) in releases later than 26.12.3

## Build Optimisations

The agent is built for size and security:

- **Reduced scope** - Vendor-specific and less used plugins are left out
- **Optimised compilation** - Size-focused builds with dead code elimination

[Learn more about build optimisations →](./build-optimisations.md)

## Support & Lifecycle

### Long-Term Support (LTS)

| Component | Timeline | Details |
|-----------|----------|---------|
| **LTS release** | Twice a year, in April and October | Supported for 24 months |
| **Regular release** | Quarterly | Supported for 6 months |
| **Security updates** | Monthly, or as needed | CVE patches and critical fixes |
| **Main builds** | Weekly | Latest build from the main branch |
| **Vulnerability Exploitability eXchange (VEX) feed** | Updated with our weekly scan | [Triaged vulnerability data](./security.md#cves) |

See the [agent repository](https://github.com/telemetryforge/agent#support--lifecycle) for the current LTS versions and their end dates.

## Testing & Quality

### Continuous Validation

- **Weekly security scans** - Agent and upstream images are scanned for known vulnerabilities
- **Integration testing** - Container, package and Kubernetes tests
- **Memory safety** - Unit tests run with AddressSanitizer and UndefinedBehaviorSanitizer

## Resources

### Technical Documentation

- [Build Optimisations](./build-optimisations.md) - Build options and measured image sizes
- [Security Hardening](./security.md) - Comprehensive security features
- [Feature Documentation](./features/index.md) - Enterprise feature guides

### Contact

For custom builds, white-label solutions, or enterprise support: **<info@telemetryforge.io>**

