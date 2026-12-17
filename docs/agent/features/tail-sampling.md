# Trace Sampling Processor

The `sampling` processor keeps a share of your traces and drops the rest. Use it to lower the cost of storing traces while keeping the ones you need.

It is a standard Fluent Bit processor, and works on traces only. To limit the number of log records, use the [`log_sampling` processor](./log-sampling.md).

| | `sampling` | `log_sampling` |
| - | ---------- | -------------- |
| Signal | Traces | Logs |
| Decides | For each trace, from its ID or its spans | For each record, from how many have passed in a time window |
| Configured under | `processors.traces` | `processors.logs` |

??? info "Acronyms used on this page"
    - `ID`: identifier
    - `OTLP`: OpenTelemetry Protocol
    - `JSON`: JavaScript Object Notation

## Sampling types

| `type` | What it keeps |
| ------ | ------------- |
| `probabilistic` | A fixed percentage of traces, chosen from the trace ID. All spans of a trace get the same answer. |
| `tail` | Whole traces that match a condition. The agent waits for the spans of a trace before it decides. |

## Run the example

This example sends the same six spans, in five traces, to a tail sampler and a probabilistic sampler. It needs Docker and `curl`, and a copy of the [documentation repository](https://github.com/telemetryforge/documentation).

```bash
./scripts/run-example.sh tail-sampling
```

Tail sampling configuration:

```yaml
--8<-- "examples/tail-sampling/fluent-bit.yaml"
```

Probabilistic sampling configuration:

```yaml
--8<-- "examples/tail-sampling/probabilistic.yaml"
```

The traces are sent as OTLP JSON:

??? example "traces.json"
    ```json
    --8<-- "examples/tail-sampling/traces.json"
    ```

Output:

```text
--8<-- "examples/tail-sampling/expected.txt"
```

`view-cart` is kept by the tail sampler because another span of the same trace, `cart-database-query`, has an error.

## Options

| Option | Default | Description |
| ------ | ------- | ----------- |
| `type` | None, required | `probabilistic` or `tail` |
| `sampling_settings` | None, required | Settings for the type, listed below |
| `conditions` | None | For `tail`: a list of conditions. Without it, every trace is kept. |

### Settings for `probabilistic`

| Setting | Default | Description |
| ------- | ------- | ----------- |
| `sampling_percentage` | `10` | Percentage of traces to keep, as a whole number |

### Settings for `tail`

| Setting | Default | Description |
| ------- | ------- | ----------- |
| `decision_wait` | `30s` | How long to wait for the spans of a trace. A decision is made between one and two times this value after the first span arrives. |
| `max_traces` | `50000` | Most traces to hold while waiting. When the limit is reached, the oldest trace is dropped. |
| `legacy_reconcile` | `false` | Releases later than 26.12.3 only. Keeps the older way of grouping the spans of a kept trace, which repeats the resource and scope for every span. |

## Conditions

A trace is kept if **any** of its spans matches **any** condition. Each condition has a `type` and its own settings.

| `type` | Settings | A span matches when |
| ------ | -------- | ------------------- |
| `status_code` | `status_codes`: list of `OK`, `ERROR` and `UNSET` | Its status is in the list |
| `latency` | `threshold_ms_low`, `threshold_ms_high` | It took at most `threshold_ms_low` milliseconds, **or** at least `threshold_ms_high`. Set one or both. |
| `string_attribute` | `key`, `values`, `match_type` | The attribute equals one of the values |
| `numeric_attribute` | `key`, `min_value`, `max_value`, `match_type` | The attribute is a number from `min_value` to `max_value` |
| `boolean_attribute` | `key`, `value` | The attribute is the boolean `value` |
| `span_count` | `min_spans`, `max_spans` | The trace has from `min_spans` to `max_spans` spans |
| `trace_state` | `values`: list of `key=value` entries | The W3C trace state has one of the entries |

The attribute conditions look at both the span attributes and the resource attributes.

`match_type` is `strict`, the default, or `exists`. With `exists`, the span matches when the attribute is present with the right type. `string_attribute` then needs no `values`, but `numeric_attribute` still needs `min_value` and `max_value`, and ignores them.

For example, to keep server errors and every trace with 20 spans or more:

```yaml
conditions:
  - type: numeric_attribute
    key: http.response.status_code
    min_value: 500
    max_value: 599
  - type: span_count
    min_spans: 20
    max_spans: 100000
```

## Limits

- Always set `sampling_settings`, even to repeat a default. Without it the agent crashes when it starts.
- `match_type: regex` is accepted for `string_attribute`, but never matches. Use `strict`.
- Traces that are waiting for a decision are held in memory, and are lost when the agent stops or reloads.
- Spans that arrive after the decision are treated as a new trace.
- Each agent decides alone. Send all spans of a trace to the same agent.
- In 26.12.3 and earlier:
    - `--dry-run` crashes after checking a file that uses this processor, and exits with code 127.
    - The `opentelemetry` input rejects JSON traces that give the status code as a number. Protobuf is not affected.
