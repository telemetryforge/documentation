# Security triage process

Each CVE we triage has its own folder here, named after the CVE, holding the [OpenVEX](https://github.com/openvex/spec/blob/main/OPENVEX-SPEC.md) (Vulnerability Exploitability eXchange) statements for it.
We use these files to generate the [list of triaged CVEs](../triaged.md) and the [VEX feed](../vex.json) for customers.

The files named `*.vex.json` are written by hand. Everything else is generated, so do not edit `vex.json` or `triaged.md`.

## Before you start

Install `vexctl` ([instructions](https://github.com/openvex/vexctl#installing)) and `jq`. Run all commands from the root of this repository.

## Choose the product

A scanner applies a statement only if the product matches the image it scans. The product is `pkg:oci/` followed by the last part of the image name:

| Image | Product |
| --- | --- |
| `ghcr.io/telemetryforge/agent`, including the `-slim` tags | `pkg:oci/agent` |
| `fluent/fluent-bit` and `ghcr.io/fluent/fluent-bit` | `pkg:oci/fluent-bit` |

These products have no version, so a statement covers every tag of the image. Check that it is true for all the versions we support, and for the `-slim` image.
To cover both images, repeat the `--product` option.

Grype and Trivy use these names. Docker Scout needs different ones, starting with `pkg:docker/`, which the script that generates the feed adds for you.

## Triage a CVE

This example uses CVE-2023-2953.

1. Create a folder for the CVE:

    ```shell
    mkdir -p docs/agent/security/triaged/CVE-2023-2953
    ```

2. If the answer needs more work, first record that we are looking at it:

    ```shell
    vexctl create --product="pkg:oci/fluent-bit" \
                --vuln="CVE-2023-2953" \
                --status="under_investigation" \
                --author="info@telemetryforge.io" \
                 | tee docs/agent/security/triaged/CVE-2023-2953/investigation.vex.json
    ```

    You can [generate the documents](#generate-the-documents) now to publish this status.

3. Once you know the answer, record it in a second file:

    ```shell
    vexctl create --product="pkg:oci/fluent-bit" \
                --vuln="CVE-2023-2953" \
                --status="not_affected" \
                --justification="vulnerable_code_not_in_execute_path" \
                --author="info@telemetryforge.io" \
                --impact-statement="Fluent Bit does not use this component directly or in the way affected in the CVE." \
                 | tee docs/agent/security/triaged/CVE-2023-2953/triaged.vex.json
    ```

    - The status must be `not_affected`, `affected`, `fixed` or `under_investigation`.
    - For `affected`, replace `--justification` and `--impact-statement` with `--action-statement`, which tells customers what to do.
    - The justification must be one of the [values in the specification](https://github.com/openvex/spec/blob/main/OPENVEX-SPEC.md#status-justifications).
    - The impact statement is shown to customers, so say plainly why the CVE does not affect them. The list of triaged CVEs cuts it at 200 characters.

## Generate the documents

```shell
./scripts/security/generate-vex-output.sh
```

For each CVE, the script merges the `*.vex.json` files into `vex.json` and adds the latest status to `triaged.md`. It then puts the latest statement for every CVE into the feed, `docs/agent/security/vex.json`.

Add all new and changed files to Git.

## Test the feed

Scan an affected image with and without the feed:

```shell
grype fluent/fluent-bit:4.0.9
grype fluent/fluent-bit:4.0.9 --vex docs/agent/security/vex.json
```

The first scan lists CVE-2023-2953 and the second does not. Trivy also accepts the feed with its own `--vex` option.

Docker Scout reads the feed too, but you have to name its author:

```shell
docker scout cves ghcr.io/telemetryforge/agent:26.12.3-slim --vex-location docs/agent/security/vex.json --vex-author info@telemetryforge.io
```

Docker Scout does not apply the feed to Docker Hub images that you scan with the `registry://` prefix.
