#!/bin/bash
# Check that published addresses respond and serve the right content.
# Usage: scripts/check-endpoints.sh [base-url]
# Set VERCEL_BYPASS_SECRET to check a protected Vercel preview.
set -euo pipefail

BASE_URL="${1:-https://docs.telemetryforge.io}"
BASE_URL="${BASE_URL%/}"

# Each line is a path, then text that the response must contain.
ENDPOINTS='
/ Telemetry Forge
/sitemap.xml https://docs.telemetryforge.io/
/agent/security/vex.json openvex.dev
/agent/security/cves.html id="known-agent-vulnerabilities"
/agent/use-cases/log-sampling.html max_logs_per_window
/security/vex.json openvex.dev
/features agent/features/index.html
/features/ agent/features/index.html
/features/log-sampling.html agent/features/log-sampling.html
/security.html agent/security.html
/security/cves.html agent/security/cves.html
/security/triaged.html agent/security/triaged.html
'

curl_args=(-sSL --max-time 30 --retry "${RETRIES:-3}" --retry-delay 5 --retry-all-errors --fail)
if [[ -n "${VERCEL_BYPASS_SECRET:-}" ]]; then
    curl_args+=(-H "x-vercel-protection-bypass: $VERCEL_BYPASS_SECRET")
fi

failed=0
while read -r path expected; do
    [[ -z "$path" ]] && continue
    if ! body="$(curl "${curl_args[@]}" "$BASE_URL$path")"; then
        echo "FAIL: $path is not reachable" >&2
        failed=1
    elif [[ "$body" != *"$expected"* ]]; then
        echo "FAIL: $path does not contain: $expected" >&2
        failed=1
    else
        echo "PASS: $path"
    fi
done <<< "$ENDPOINTS"
exit "$failed"
