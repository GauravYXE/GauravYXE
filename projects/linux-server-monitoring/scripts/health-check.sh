#!/usr/bin/env bash
set -Eeuo pipefail

missing=0
for cmd in awk date df free hostname nproc; do
  if command -v "$cmd" >/dev/null 2>&1; then
    printf '[OK]      %-10s %s\n' "$cmd" "$(command -v "$cmd")"
  else
    printf '[MISSING] %s\n' "$cmd"
    missing=1
  fi
done

if [[ -r /proc/loadavg ]]; then
  echo "[OK]      /proc/loadavg is readable"
else
  echo "[MISSING] /proc/loadavg is not readable (Linux required)"
  missing=1
fi

if command -v systemctl >/dev/null 2>&1; then
  echo "[OK]      systemctl is available"
else
  echo "[INFO]    systemctl not found; timer installation requires systemd"
fi

exit "$missing"
