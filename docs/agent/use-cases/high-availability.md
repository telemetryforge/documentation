# Survive a Backend Outage

Use this guide if you must not lose logs when your log backend goes down. The agent keeps undelivered records on disk, retries until the backend returns, and carries on after its own restart.

## Problem

By default, the agent buffers records in memory and retries a failed delivery once. If the backend is down for longer than that, the records are dropped. If the agent restarts during the outage, everything in memory is lost, even with unlimited retries.

## Architecture

```text
application log -> tail input -> chunks on disk -> http output -> backend
                   position in                     retries until
                   tail.db                         accepted
```

The agent groups records into chunks. With filesystem buffering, each chunk is a file that is deleted only when the output has finished with it. After a restart, the agent loads the remaining chunks and sends them again.

## Complete Configuration

```yaml title="fluent-bit.yaml"
--8<-- "examples/high-availability/fluent-bit.yaml"
```

Three settings work together, and you need all of them:

- `storage.path` in `service` and `storage.type: filesystem` on **each input** put the chunks on disk.
- `retry_limit: no_limits` on the output keeps retrying. The default is one retry.
- `db` on the `tail` input stops the agent from reading the file again, or skipping part of it, after a restart.

`/buffer` must be on storage that outlives the agent, such as a Docker volume or a Kubernetes persistent volume. The agent image runs as user 9876, which must be able to write to it.

??? example "Docker Compose file and test backend"

    The test backend is a second agent that writes what it receives to a file. Replace it, and the `http` output, with your own backend.

    ```yaml title="compose.yaml"
    --8<-- "examples/high-availability/compose.yaml"
    ```

    ```yaml title="backend.yaml"
    --8<-- "examples/high-availability/backend.yaml"
    ```

## Run It

You need Docker with Compose, and `curl`. From a clone of the [documentation repository](https://github.com/telemetryforge/documentation):

```bash
./scripts/run-example.sh high-availability
```

The script sends numbered records, causes an outage and compares what the backend received with what was sent. It takes one to two minutes. It uses this image:

```bash
--8<-- "scripts/run-example.sh:image"
```

These are the steps of the main test. The backend stops, the agent is killed (`SIGKILL`) and restarted while the backend is down, and then the backend returns:

```bash
--8<-- "examples/high-availability/run.sh:outage"
```

The other scenarios change one thing each, to show where records are lost or duplicated.

## Expected Output

```text
--8<-- "examples/high-availability/expected.txt"
```

`received` counts different records. `duplicate` counts records that arrived more than once.

| Scenario | What happened |
| --- | --- |
| Disk buffer, agent killed in outage | The configuration above. Nothing is lost |
| Memory buffer, agent killed in outage | The same test with `storage.type: memory`. The 100 records in memory are lost |
| Default retry limit | `retry_limit` is removed. The agent retries once, then drops the records |
| Buffer full | `storage.total_limit_size` is 100 KB. Ten 20 KB records arrive during the outage, and only the newest three fit |
| Backend rejects the request | The backend answers with HTTP status 400. The agent drops the records without a retry |
| Agent killed before the answer | The backend has the records, but the agent did not see the answer. It sends them again after the restart |
| Two nodes, one stays down | See [Fail over to another node](#fail-over-to-another-node) |
| Archive, then replay all of it | See [Archive and replay](#archive-and-replay) |

## Tuning

| Option | Default | Trade-off |
| --- | --- | --- |
| `storage.total_limit_size` (output) | No limit | Sets how long an outage you can survive. Without a limit, a long outage can fill the disk |
| `retry_limit` (output) | `1` | `no_limits` keeps old chunks until they are delivered or pushed out by newer ones |
| `scheduler.cap` (service) | `2000` seconds | The longest wait between retries. A low value drains the buffer sooner after an outage, but sends more requests to a backend that is recovering |
| `scheduler.base` (service) | `5` seconds | The shortest wait between retries. The upper limit of the wait doubles after each attempt, up to `scheduler.cap` |
| `storage.sync` (service) | `normal` | `full` waits for each write to reach the disk. It protects better against a host crash or power cut, but is slower |
| `storage.backlog.mem_limit` (service) | `100M` | Memory for chunks loaded after a restart. A lower value uses less memory, but drains the backlog more slowly |

### Size the buffer

Multiply your log rate by the longest outage you want to survive, then add some headroom. For example, 1 MB per second for four hours is 14.4 GB, so set `storage.total_limit_size: 20G`. Keep the total for all outputs below the free space on the disk.

Use the rate inside the agent, not the size of the original files. Added metadata, such as Kubernetes labels, makes records larger.

### Watch the buffer

The agent reports these metrics at `http://<agent>:2020/api/v2/metrics/prometheus`:

| Metric | Use |
| --- | --- |
| `fluentbit_output_chunk_available_capacity_percent` | Space left under `storage.total_limit_size`. Alert before it reaches zero |
| `fluentbit_output_dropped_records_total` | Records dropped because the buffer was full, the retry limit was reached or the backend rejected them. Alert on any increase |
| `fluentbit_output_retries_total` | Increases while a backend is unavailable |

The agent also logs a warning when it deletes a chunk to make room.

## Alternatives

Disk buffering delays records until the backend returns. If you need them sooner, or need a second copy, add one of these.

| Approach | During the outage | Cost |
| --- | --- | --- |
| Disk buffer | Records wait on the agent's disk | Disk space on each host |
| Fail over to another node | Records go to a node that is still up | A second node that shares or merges its data with the first |
| Send to two backends | The second backend has every record | Twice the traffic and storage |
| Archive and replay | Records are in the archive, and you send them again later | Archive storage, a manual step and duplicates |

### Fail over to another node

The `forward` output can use a list of nodes. It takes the next node for each delivery, so a chunk that fails on one node is normally retried on another. It does not remember which nodes are down, so with many chunks, some need several retries. Each chunk goes to one node, not to all of them.

```yaml title="failover.yaml"
--8<-- "examples/high-availability/failover.yaml"
```

```yaml title="nodes.yaml"
--8<-- "examples/high-availability/nodes.yaml"
```

Set `require_ack_response` on every node, as above. With a node list, the agent ignores this option on the output itself. Without it, a chunk sent to a node that is shutting down can be lost, because the agent treats it as delivered once it is sent.

In the test, the first node is stopped partway through and stays down. Every record still arrives. Keep disk buffering on, because both nodes can be down at the same time.

The nodes must accept the Forward protocol, as Fluent Bit, Fluentd and the Telemetry Forge Agent do. For an output that does not support a node list, put a load balancer in front of the backend.

The `fallback` setting in routing rules is not a failover. It is used at startup if the named output does not exist, not when a backend goes down.

### Send to two backends

Add a second output with the same `match`. Each output receives every record and has its own retries and `storage.total_limit_size`, so one backend can be down without delaying the other. The archive configuration below uses the same method.

### Archive and replay

Write a second copy to cheap storage, then send it to the backend after the outage. This covers outages that are longer than your buffer can hold. This example archives to a local file. For production, use storage outside the host, such as the `s3` output.

```yaml title="archive.yaml"
--8<-- "examples/high-availability/archive.yaml"
```

The agent has no replay plugin. To replay, run a second agent that reads the archive once and then stops:

```yaml title="replay.yaml"
--8<-- "examples/high-availability/replay.yaml"
```

The test replays the whole archive, so the 200 records that had already arrived are duplicated. Replay only the files from the outage, or give each record a unique ID that your backend can use to ignore copies.

Replayed records get the time of the replay unless you parse the original time from the log line. Set a `parser` with a `time_key` on the replay input if your records contain a timestamp.

## Limits

Delivery is **at least once** while the buffer has space and the backend accepts the records. It is never exactly once.

### Where records can be lost

- **The buffer is full.** The agent deletes the oldest chunks to make room for new ones. `storage.pause_on_chunks_overlimit` does not prevent this. It counts chunks in memory, and chunks that wait for a retry are usually only on disk. In our test with the option on, records were still dropped at the size limit.
- **The retry limit is reached.** The chunk is dropped. Use `no_limits` on every output that must not lose data.
- **The backend rejects the records.** The `http` output drops a chunk without a retry if the answer is a 4xx status, except 408 and 429. `no_limits` does not change this. A wrong password or an invalid record therefore loses data while the backend is up.
- **The agent is killed with records in memory.** This affects every input without `storage.type: filesystem`. A normal stop during an outage loses them too, because the agent waits only five seconds for deliveries by default (`grace`).
- **The host crashes.** With `storage.sync: normal`, the newest writes may not have reached the disk yet.
- **The disk is lost.** The buffer is a single copy on one host.
- **The source cannot wait.** Records sent over the network while the agent is down are lost unless the sender retries. A log file is safer, because the agent continues from its last position, unless the file was rotated away in the meantime.

To keep chunks that were rejected or reached the retry limit, set `storage.keep.rejected: on` in `service`. The agent copies them to the `rejected` directory under `storage.path`, and they stay there after a restart. It does not send them again, so use them for investigation, and watch the size of the directory.

### Where records can be duplicated

- **The answer is lost.** If the agent is killed, the connection breaks or the request times out after the backend stored the records, the agent sends the whole chunk again. The `http` output waits 60 seconds for an answer by default (`http.response_timeout`). A value that is too low for a slow backend causes duplicates.
- **The archive is replayed.** Every record that had already arrived is sent again.

If duplicates are a problem, give each record a unique ID at the source and let the backend ignore an ID that it already has.

### Order

Retried chunks arrive after newer ones. Sort by the record's timestamp, not by arrival time.
