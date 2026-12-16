# documentation

This repo contains the docs provided by <https://docs.telemetryforge.io>.
Documentation is generated via `mkdocs` and hosted in Vercel.

## Building the site

Pull requests run this build, which fails on any warning. The site is written to `site/`:

```bash
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD":/docs --entrypoint sh \
  squidfunk/mkdocs-material -c "pip install -q -r requirements.txt && python3 -m mkdocs build --strict"
```

## Tested examples

Use case pages embed files from [`examples/`](examples/README.md), and each pull request runs them against the agent image:

```bash
./scripts/run-example.sh --all
```

## Security reporting

The security documentation is all generated via [`scripts/security/run-scans.sh`](scripts/security/run-scans.sh) once a week automatically.
The versions to be scanned (OSS and commercial) are configured in [`scripts/security/scan-config.json`](scripts/security/scan-config.json).

Markdown templates are provided for Grype in [`scripts/security/templates/grype-markdown.tmpl`](scripts/security/templates/grype-markdown.tmpl).

[Instructions are provided](./docs/agent/security/triaged/README.md) for how to triage CVEs.
