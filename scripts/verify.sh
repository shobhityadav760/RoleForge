#!/usr/bin/env bash
set -euo pipefail

# Project 02 - Verification Script
BASE_DIR="${BASE_DIR:-/common}"
PASS=0
FAIL=0

check() {
    local label="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        printf '[PASS] %s\n' "$label"
        PASS=$((PASS + 1))
    else
        printf '[FAIL] %s\n' "$label"
        FAIL=$((FAIL + 1))
    fi
}

check "Group sysadmin exists" getent group sysadmin
check "Group devs exists" getent group devs
check "Group auditors exists" getent group auditors
check "User natasha in sysadmin" bash -c "id -nG natasha | grep -qw sysadmin"
check "User sarah in sysadmin" bash -c "id -nG sarah | grep -qw sysadmin"
check "User barry has UID 2112" bash -c '[[ "$(id -u barry)" == "2112" ]]'
check "User harry has /sbin/nologin shell" bash -c '[[ "$(getent passwd harry | cut -d: -f7)" == "/sbin/nologin" ]]'
check "User harry NOT in sysadmin" bash -c '! id -nG harry | grep -qw sysadmin'
check "SGID + 2770 on ${BASE_DIR}/sysadmin" bash -c "[[ \"\$(stat -c '%a' '${BASE_DIR}/sysadmin')\" == '2770' ]]"
check "sudoers drop-in valid" visudo -cf /etc/sudoers.d/ops
check "mysearch executable in /usr/local/bin" test -x /usr/local/bin/mysearch

echo "---"
printf 'Summary: %d passed, %d failed\n' "$PASS" "$FAIL"
[[ $FAIL -eq 0 ]]
