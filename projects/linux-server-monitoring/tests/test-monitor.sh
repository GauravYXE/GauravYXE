#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

CONFIG="$TEMP_DIR/test.conf"
LOG="$TEMP_DIR/monitor.log"

cat > "$CONFIG" <<EOF
CPU_WARNING=100
CPU_CRITICAL=100
MEMORY_WARNING=100
MEMORY_CRITICAL=100
DISK_WARNING=100
DISK_CRITICAL=100
FILESYSTEMS=("/")
LOG_FILE="$LOG"
ALERT_EMAIL=""
VERBOSE=false
EOF

bash -n "$ROOT_DIR/scripts/monitor.sh"
bash -n "$ROOT_DIR/scripts/health-check.sh"
bash -n "$ROOT_DIR/scripts/install.sh"

set +e
output="$(bash "$ROOT_DIR/scripts/monitor.sh" --config "$CONFIG")"
status=$?
set -e
[[ "$status" -eq 0 || "$status" -eq 2 ]]
grep -q "Monitoring started" <<< "$output"
grep -q "Monitoring completed" <<< "$output"
[[ -s "$LOG" ]]

dry_output="$(bash "$ROOT_DIR/scripts/monitor.sh" --config "$CONFIG" --dry-run)"
grep -q "Status:" <<< "$dry_output"

echo "All basic tests passed."
