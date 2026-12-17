# Features

This section documents the features that the Telemetry Forge Agent adds to Fluent Bit, and some standard ones.

## Configuration Management

- **[Git Configuration Auto-Reload](git-config-auto-reload.md)** - Automatically reload Fluent Bit configuration from a Git repository when changes are detected
- **[Environment Variables](environment-variables.md)** - Runtime variables available for configuration
- **[Fleet Manager connection](../../fleet-manager/connect-agents.md)** - Report agents to Fleet Manager with the `telemetryforge` plugin

## Data Processing

- **[Record Deduplication](record-deduplication.md)** - Remove repeated log records at the source
- **[Log Sampling](log-sampling.md)** - Keep a sample of log records to reduce volume
- **[Trace Sampling](tail-sampling.md)** - Keep a share of traces, by trace identifier (ID) or by what the trace contains (standard Fluent Bit)
- **[Type Converter](type-converter.md)** - Change the type of a field (standard Fluent Bit)

## Security

- **[FIPS mode](fips-mode.md)** - Use only the OpenSSL FIPS provider for cryptography

## Artificial intelligence (AI)

- **[AI filtering and routing](llm-tagging.md)** - Automatically tag records using a large language model (LLM) prompt to easily route data

