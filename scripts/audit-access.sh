#!/usr/bin/env bash
set -euo pipefail

# Project 02 - Access & Governance Audit Script
BASE_DIR="${1:-/common}"

echo "=== Access Governance Audit ($(date -u +%Y-%m-%dT%H:%M:%SZ)) ==="

echo
echo "--- Non-system users (UID >= 1000) ---"
awk -F: '$3 >= 1000 && $3 < 65534 {printf "%-15s UID=%-6s GID=%-6s SHELL=%s\n", $1, $3, $4, $7}' /etc/passwd

echo
echo "--- Team Groups ---"
for grp in sysadmin devs auditors; do
    if getent group "$grp" >/dev/null 2>&1; then
        getent group "$grp"
    else
        echo "[MISSING] group $grp"
    fi
done

echo
echo "--- Collaborative Directories (${BASE_DIR}) ---"
if [[ -d "$BASE_DIR" ]]; then
    ls -ld "$BASE_DIR"/* 2>/dev/null || echo "No subdirectories found."
else
    echo "[MISSING] ${BASE_DIR}"
fi

echo
echo "--- Sudoers Syntax Validation ---"
if command -v visudo >/dev/null 2>&1 && [[ $EUID -eq 0 ]]; then
    visudo -c
else
    echo "Skipped (requires root + visudo)."
fi
