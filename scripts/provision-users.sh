#!/usr/bin/env bash
set -euo pipefail

# Project 02 - Provision groups, fixed-UID users, nologin accounts,
# SGID collaborative directories, sudoers drop-in, and /usr/local/bin/mysearch.

DRY_RUN=false
BASE_DIR="/common"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
MANIFEST="$PROJECT_DIR/configs/teams.conf"
SUDOERS_SRC="$PROJECT_DIR/configs/sudoers-ops"
SUDOERS_DST="/etc/sudoers.d/ops"

usage() {
    cat <<EOF
Usage: sudo $0 [OPTIONS]

Options:
  --dry-run        Print actions without modifying the system
  --base-dir PATH  Root directory for team workspaces (default: /common)
  -h, --help       Show this help message
EOF
}

run_cmd() {
    if $DRY_RUN; then
        printf '[DRY-RUN] %s\n' "$*"
    else
        "$@"
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=true ;;
        --base-dir) BASE_DIR="$2"; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
    shift
done

if ! $DRY_RUN && [[ $EUID -ne 0 ]]; then
    echo "Error: run as root (or pass --dry-run)." >&2
    exit 1
fi

echo "==> Step 1: Validate sudoers drop-in syntax"
if command -v visudo >/dev/null 2>&1; then
    run_cmd visudo -cf "$SUDOERS_SRC"
else
    echo "Note: visudo not found on this host; skipping local syntax check."
fi

echo "==> Step 2: Create groups and SGID collaborative directories under ${BASE_DIR}"
for grp in sysadmin devs auditors; do
    if ! getent group "$grp" >/dev/null 2>&1; then
        run_cmd groupadd "$grp"
    fi
    run_cmd mkdir -p "${BASE_DIR}/${grp}"
    run_cmd chgrp "$grp" "${BASE_DIR}/${grp}"
    run_cmd chmod 2770 "${BASE_DIR}/${grp}"
done

echo "==> Step 3: Provision users from ${MANIFEST}"
while IFS=: read -r username uid group shell; do
    [[ -z "$username" || "$username" == \#* ]] && continue

    user_args=(-m -s "$shell")
    if [[ "$uid" != "auto" ]]; then
        user_args+=(-u "$uid")
    fi

    if id "$username" >/dev/null 2>&1; then
        echo "User ${username} already exists; ensuring shell and group membership."
        run_cmd usermod -s "$shell" "$username"
    else
        run_cmd useradd "${user_args[@]}" "$username"
    fi

    if [[ "$group" != "none" ]]; then
        run_cmd usermod -aG "$group" "$username"
    fi
done < "$MANIFEST"

echo "==> Step 4: Install scoped sudoers drop-in"
run_cmd install -o root -g root -m 0440 "$SUDOERS_SRC" "$SUDOERS_DST"

echo "==> Step 5: Install mysearch audit utility to /usr/local/bin/mysearch"
run_cmd install -o root -g root -m 0755 "$SCRIPT_DIR/mysearch" /usr/local/bin/mysearch

echo "Provisioning complete."
echo "Set passwords securely as needed: passwd <username>  (and consider: chage -d 0 <username>)"
