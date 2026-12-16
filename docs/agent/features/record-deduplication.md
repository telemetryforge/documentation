# Record Deduplication

The `dedup` processor removes repeated log records at the source, before they are sent downstream. It keeps a hash of each record it has seen in a local RocksDB database, and drops any record with the same hash until the time to live (TTL) expires.

## When to use it

Deduplication helps when:

- Applications retry operations and log the same error many times
- Load balancers or probes generate repetitive health check logs
- The same lines are read again, for example after a log file is copied

Do not use it on audit or security logs, or where the number of occurrences matters. Only the first copy of each record is sent, and nothing in that record shows how many were removed.

## Quick example

Create `app.log`. The first three records differ only in `timestamp` and `trace_id`:

```json
{"level":"error","message":"db timeout","timestamp":"10:00:01","trace_id":"a1"}
{"level":"error","message":"db timeout","timestamp":"10:00:02","trace_id":"b2"}
{"level":"error","message":"db timeout","timestamp":"10:00:03","trace_id":"c3"}
{"level":"info","message":"ready","timestamp":"10:00:04","trace_id":"d4"}
```

Create `dedup.yaml`:

```yaml
service:
  flush: 1
  log_level: info
  # Only needed to read the metrics
  http_server: on

parsers:
  - name: json-lines
    format: json

pipeline:
  inputs:
    - name: tail
      tag: app.logs
      path: /logs/app.log
      read_from_head: true
      parser: json-lines
      processors:
        logs:
          - name: dedup
            ttl: 3600s
            # Ignore these top-level fields when comparing records
            ignore_regexes: '^(timestamp|trace_id)$'

  outputs:
    - name: stdout
      match: app.logs
      format: json_lines
```

Run it:

```bash
docker run --rm -it --name dedup-example \
  -v "$PWD:/logs:ro" \
  ghcr.io/telemetryforge/agent:26.12.3 -c /logs/dedup.yaml
```

Two of the four records are kept:

```text
{"date":1797431770.115502,"level":"error","message":"db timeout","timestamp":"10:00:01","trace_id":"a1"}
{"date":1797431770.115533,"level":"info","message":"ready","timestamp":"10:00:04","trace_id":"d4"}
```

## Configuration parameters

| Parameter | Type | Default | Description |
| --------- | ---- | ------- | ----------- |
| `ttl` | Time | `3600s` | How long a record is remembered. The time is counted from the first copy, and later duplicates do not extend it. |
| `cache_size` | Size | `100M` | RocksDB block cache size |
| `write_buffer_size` | Size | `64M` | RocksDB write buffer size |
| `compact_interval` | Time | `300s` | How often the database is compacted to remove expired entries |
| `ignore_fields` | String or list | _(none)_ | Exact names of fields to leave out of the comparison. Use dots for a nested field, such as `kubernetes.pod_id`. |
| `ignore_regexes` | String or list | _(none)_ | Regular expressions for names of top-level fields to leave out of the comparison |

### Ignoring fields

Records are compared on their full content, so a changing field such as a timestamp or request ID makes every record unique. Leave those fields out with `ignore_fields` or `ignore_regexes`:

```yaml
processors:
  logs:
    - name: dedup
      ttl: 3600s
      ignore_fields:
        - timestamp
        - request_id
      ignore_regexes:
        - '.*_time$'
        - '^trace_.*'
```

A string holds one name or one pattern, and is not split on commas or spaces. Use a list for several.

The time that Fluent Bit assigns to the record (`date` in the output above) is not part of the comparison, so you do not need to ignore it.

### Restarts

A record that was seen before a restart is still a duplicate afterwards, until its `ttl` expires.

## Metrics

Metrics need `http_server: on`. They are available only from the version 2 endpoint:

```bash
curl -s http://localhost:2020/api/v2/metrics/prometheus | grep dedup
```

If you run the quick example in a container, add `-p 2020:2020` to the `docker run` command.

| Metric | Type | Description |
| ------ | ---- | ----------- |
| `fluentbit_processor_dedup_records_processed_total` | Counter | Records processed |
| `fluentbit_processor_dedup_records_removed_total` | Counter | Duplicate records removed |
| `fluentbit_processor_dedup_records_kept_total` | Counter | Unique records kept |
| `fluentbit_processor_dedup_disk_size_bytes` | Gauge | Size of the database files on disk |
| `fluentbit_processor_dedup_live_data_size_bytes` | Gauge | Estimated size of live data in the database |
| `fluentbit_processor_dedup_compactions_total` | Counter | Database compactions performed |

Each metric has one label, `name`, which identifies the processor. For the quick example:

```text
fluentbit_processor_dedup_records_processed_total{name="dedup.0"} 4
fluentbit_processor_dedup_records_removed_total{name="dedup.0"} 2
fluentbit_processor_dedup_records_kept_total{name="dedup.0"} 2
```

A counter appears only after its first event, so `compactions_total` is missing until the first `compact_interval` has passed.

## Use cases

These examples use the single string form, which has the widest version support.

### Load balancer access logs

Keep one copy of each health check per hour:

```yaml
processors:
  logs:
    - name: dedup
      ttl: 3600s
      ignore_regexes: '^(timestamp|request_id|source_ip)$'
```

### Kubernetes logs

Kubernetes metadata is nested under one `kubernetes` field. To treat the same message from different pods as a duplicate in any release, ignore the whole field:

```yaml
processors:
  logs:
    - name: dedup
      ttl: 3600s
      ignore_regexes: '^(time|kubernetes)$'
```

The record that is kept still has its own `kubernetes` metadata, but the copies from other pods are removed.

## Known limitations

- **Whole batches can be lost.** In agent 26.12.3 and earlier, if the last record in a batch is a duplicate, every record in that batch is dropped.
- **Regular expressions match top-level field names only.** To ignore a nested field, use `ignore_fields`.
- **State is not shared.** Duplicates are found only within one processor. Two inputs, or two agents, reading the same source each send their own copy.
- **Retries after the input are not covered.** A duplicate created by an output that retries a delivery is not removed.
