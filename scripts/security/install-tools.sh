#!/bin/bash
set -euo pipefail
# Install the tools needed by run-scans.sh, retrying as release downloads can fail.
# To try it locally without root: INSTALL_DIR=/tmp/tools ./scripts/security/install-tools.sh

INSTALL_DIR=${INSTALL_DIR:-/usr/local/bin}
INSTALL_ATTEMPTS=${INSTALL_ATTEMPTS:-5}
INSTALL_RETRY_SECONDS=${INSTALL_RETRY_SECONDS:-10}

mkdir -p "$INSTALL_DIR"

# Only use sudo if we need it
SUDO=()
if [[ ! -w "$INSTALL_DIR" ]]; then
    SUDO=(sudo)
fi

function installTool() {
    local tool=${1:?Tool is required}
    local attempt

    for ((attempt = 1; attempt <= INSTALL_ATTEMPTS; attempt++)); do
        if curl -sSfL "https://get.anchore.io/$tool" | "${SUDO[@]}" sh -s -- -b "$INSTALL_DIR"; then
            return 0
        fi
        echo "Attempt $attempt of $INSTALL_ATTEMPTS to install $tool failed"
        if ((attempt < INSTALL_ATTEMPTS)); then
            sleep "$INSTALL_RETRY_SECONDS"
        fi
    done

    echo "ERROR: Failed to install $tool"
    return 1
}

installTool grype
installTool syft
