# Log Sampling Processor

The `log_sampling` processor limits how many log records continue through the pipeline. Use it to reduce volume where you need a sample and not every record.

## Sampling strategies

| `window_type` | What it does |
| ------------- | ------------ |
| `fixed` | Keeps the first N records in each time window |
| `sliding` | Keeps up to N records over a rolling period |
| `exponential` | Keeps a random share of records, and lowers that share over time |

Sampled records are dropped for good. Do not sample audit or security logs.

To sample traces, use the [`sampling` processor](./tail-sampling.md).

## Configuration parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `window_type` | string | `fixed` | Sampling strategy: `fixed`, `sliding` or `exponential` |
| `window_size` | integer | `60` | Window length in seconds, for `fixed` and `sliding` |
| `max_logs_per_window` | integer | `1000` | Most records to keep per window, for `fixed` and `sliding` |
| `decay_base_rate` | float | `0.1` | Share of records to keep at the start, from 0.0 to 1.0, for `exponential` |
| `decay_factor` | float | `0.95` | The share is multiplied by this value after each interval, for `exponential` |
| `decay_interval` | integer | `60` | Interval length in seconds, for `exponential` |

Set `window_size` on a line after `window_type`. Setting `window_type` replaces any `window_size` that comes before it.

## Fixed window

This complete example generates 100 records per second for 10 seconds and keeps the first 50 in each 5-second window:

```yaml
service:
  flush: 1
  log_level: info

pipeline:
  inputs:
    - name: dummy
      tag: app.debug
      dummy: '{"log":"debug message"}'
      rate: 100
      samples: 1000
      processors:
        logs:
          - name: log_sampling
            window_type: fixed
            window_size: 5
            max_logs_per_window: 50

  outputs:
    - name: stdout
      match: app.debug
      format: json_lines
```

Of the 1,000 records, 150 are kept: 50 in each of the three windows that the 10 seconds cover. You may see 100 if the run lines up with only two windows.

Windows follow the timestamp in each record, not the time it is read. If you read old logs with their original timestamps, no new window opens, and only the first `max_logs_per_window` records are kept.

## Sliding window

Keep at most 500 records in any 30-second period:

```yaml
processors:
  logs:
    - name: log_sampling
      window_type: sliding
      window_size: 30
      max_logs_per_window: 500
```

## Exponential decay

Keep every record at first, then halve the share every 5 minutes:

```yaml
processors:
  logs:
    - name: log_sampling
      window_type: exponential
      decay_base_rate: 1.0
      decay_factor: 0.5
      decay_interval: 300
```

The share is counted from when the agent starts or reloads its configuration, and never falls below 0.1% of records. This suits applications that are only of interest shortly after start-up. It does not react to the volume of logs.

## Limits

- **Whole batches can be lost.** In agent 26.12.3 and earlier, if sampling drops the last record in a batch, every record in that batch is dropped.
