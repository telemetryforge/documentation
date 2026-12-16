# Tested examples

Each directory is one example. Pages in `docs/agent/use-cases/` embed these files, and the `Docs` workflow runs them on every pull request.

| File | Purpose |
| --- | --- |
| `run.sh` | Runs the example and prints a short result. Put logs in `$WORK_DIR/*.log` |
| `expected.txt` | The exact output of `run.sh` |
| Configuration | The complete files that the page embeds |

Run one example, or all of them:

```bash
./scripts/run-example.sh log-sampling
./scripts/run-example.sh --all
```

The script sets `AGENT_IMAGE` and an empty `WORK_DIR`, then compares the output with `expected.txt`. To update the agent version, change `DEFAULT_AGENT_IMAGE` in `scripts/run-example.sh`.

## Add an example

1. Copy `log-sampling/` to `examples/<name>/`.
2. Print only values that are the same on every run, such as record counts. Do not print times or container IDs.
3. Remove everything that `run.sh` starts, including when it fails. Use `trap`.
4. Check that the example fails when you break the configuration.
5. Add `docs/agent/use-cases/<name>.md` from the template below, and link it in `mkdocs.yml` and `docs/agent/use-cases/index.md`.

## Page template

````markdown
# <Outcome>

<Who this is for and what they get, in two sentences.>

## Problem

## Architecture

## Complete Configuration

```yaml
--8<-- "examples/<name>/fluent-bit.yaml"
```

## Run It

```bash
./scripts/run-example.sh <name>
```

```bash
--8<-- "scripts/run-example.sh:image"
```

## Expected Output

```text
--8<-- "examples/<name>/expected.txt"
```

## Tuning

## Limits
````
