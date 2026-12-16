# Keep a Log Burst Under Control

Use this guide if a failing dependency can flood your log backend with repeated errors. The agent keeps the first records in each time window and drops the rest before they leave the host.

!!! warning "Known fault: whole batches can be lost"
    In agent 26.12.3 and earlier 26.12 releases, if sampling drops the last record in a batch, every record in that batch is lost. Read [Limits](#limits) before using this in production.

## Problem

An application normally writes one log record per second. A dependency times out, and the application writes 200 errors in two seconds. The first few errors explain the fault. The rest add cost and load.

## Architecture

```text
application log -> tail input -> log_sampling processor -> output
                                 20 records per 10 seconds
```

Sampling runs as a processor on the input, so dropped records never reach the output. This example writes to standard output. Replace the `stdout` output with your own backend.

## Complete Configuration

```yaml
--8<-- "examples/log-sampling/fluent-bit.yaml"
```

## Run It

From a clone of the [documentation repository](https://github.com/telemetryforge/documentation):

```bash
./scripts/run-example.sh log-sampling
```

The script creates one minute of logs, runs the agent in Docker and counts the records before and after sampling. It uses this image:

```bash
--8<-- "scripts/run-example.sh:image"
```

## Expected Output

```text
--8<-- "examples/log-sampling/expected.txt"
```

The burst falls in one 10-second window. That window keeps its first 20 records: one `info` record, then 19 errors. The other 181 errors and nine `info` records are dropped. The other five windows stay under the limit and keep everything.

## Tuning

| Option | Effect |
| --- | --- |
| `max_logs_per_window` | Set it well above your normal traffic for one window, so that only bursts are sampled |
| `window_size` | A shorter window recovers sooner after a burst, but allows more records per minute at the same limit |

See [Log Sampling](../features/log-sampling.md) for the other window types.

## Limits

- **Whole batches can be lost.** In the agent versions we tested (26.12.1 and 26.12.3), all records in a batch are lost if its last record is dropped. This example avoids the fault because normal traffic follows the burst in the same batch. Live traffic will not always do that.
- **The sliding window can drop traffic under its limit.** With steady traffic, its count does not go down as old records leave the window. We saw this in agent 26.12.3. This example uses the fixed window, which does not have this fault.
- **Sampling ignores content.** Once a window is full, every record is dropped, whatever its level. Do not sample audit or security logs.
- **The limit covers the whole input.** One noisy file can use up the window for every other file that the same input reads.
- **Windows follow record timestamps.** The first window opens when the agent starts. Older logs that you replay all count towards that window, so only the first `max_logs_per_window` records are kept.
