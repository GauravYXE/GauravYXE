#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config/monitor.conf"
DRY_RUN=false

usage() {
  cat <<'USAGE'
Usage: monitor.sh [--config PATH] [--dry-run] [--help]
  --config PATH  Load a configuration file.
  --dry-run      Print the report without appending to the configured log.
  --help         Show this help.
USAGE
}

while (($#)); do
  case "$1" in
    --config)
      [[ $# -ge 2 ]] || { echo "Missing value for --config" >&2; exit 2; }
      CONFIG_FILE="$2"
      shift 2
      ;;
    --dry-run) DRY_RUN=true; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -r "$CONFIG_FILE" ]] || { echo "Configuration file is not readable: $CONFIG_FILE" >&2; exit 1; }
# shellcheck source=/dev/null
source "$CONFIG_FILE"

: "${CPU_WARNING:=70}"
: "${CPU_CRITICAL:=90}"
: "${MEMORY_WARNING:=75}"
: "${MEMORY_CRITICAL:=90}"
: "${DISK_WARNING:=80}"
: "${DISK_CRITICAL:=95}"
: "${LOG_FILE:=/var/log/linux-server-monitor/monitor.log}"
: "${ALERT_EMAIL:=}"
: "${VERBOSE:=false}"
if ! declare -p FILESYSTEMS >/dev/null 2>&1; then
  FILESYSTEMS=("/")
fi

for cmd in awk date df free hostname nproc; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing dependency: $cmd" >&2; exit 1; }
done
[[ -r /proc/loadavg ]] || { echo "This script requires Linux /proc/loadavg" >&2; exit 1; }

validate_threshold() {
  local name="$1" value="$2"
  [[ "$value" =~ ^[0-9]+$ ]] && (( value <= 100 )) || {
    echo "Invalid $name=$value; expected an integer from 0 to 100" >&2
    exit 1
  }
}
validate_threshold CPU_WARNING "$CPU_WARNING"
validate_threshold CPU_CRITICAL "$CPU_CRITICAL"
validate_threshold MEMORY_WARNING "$MEMORY_WARNING"
validate_threshold MEMORY_CRITICAL "$MEMORY_CRITICAL"
validate_threshold DISK_WARNING "$DISK_WARNING"
validate_threshold DISK_CRITICAL "$DISK_CRITICAL"

timestamp="$(date '+%Y-%m-%d %H:%M:%S %Z')"
host="$(hostname 2>/dev/null || printf 'unknown')"
report=()
alerts=()

report_line() {
  report+=("$1")
  printf '%s\n' "$1"
}

check_threshold() {
  local metric="$1" value="$2" warning="$3" critical="$4"
  if (( value >= critical )); then
    alerts+=("CRITICAL: $metric is ${value}% (critical threshold: ${critical}%)")
  elif (( value >= warning )); then
    alerts+=("WARNING: $metric is ${value}% (warning threshold: ${warning}%)")
  fi
}

# Normalize one-minute load average against CPU core count.
# This indicates system load pressure; it is not CPU busy percentage.
load_1m="$(awk '{print $1}' /proc/loadavg)"
cpu_cores="$(nproc)"
(( cpu_cores > 0 )) || cpu_cores=1
cpu_load_pct="$(awk -v load="$load_1m" -v cores="$cpu_cores" 'BEGIN {
  printf "%d", (load / cores) * 100
}')"

read -r memory_total memory_used < <(free -b | awk '$1 == "Mem:" {print $2, $3}')
[[ "${memory_total:-}" =~ ^[0-9]+$ && "${memory_used:-}" =~ ^[0-9]+$ ]] || {
  echo "Unable to read memory statistics from free" >&2
  exit 1
}
(( memory_total > 0 )) || { echo "Reported memory total is zero" >&2; exit 1; }
memory_pct=$(( memory_used * 100 / memory_total ))

report_line "[$timestamp] Monitoring started (host=$host)"
report_line "CPU load: 1m=$load_1m, cores=$cpu_cores, normalized_load=${cpu_load_pct}%"
report_line "Memory: ${memory_used}/${memory_total} bytes used (${memory_pct}%)"
check_threshold "Normalized CPU load" "$cpu_load_pct" "$CPU_WARNING" "$CPU_CRITICAL"
check_threshold "Memory" "$memory_pct" "$MEMORY_WARNING" "$MEMORY_CRITICAL"

for mount_point in "${FILESYSTEMS[@]}"; do
  if ! df -P "$mount_point" >/dev/null 2>&1; then
    alerts+=("WARNING: unable to query filesystem mount $mount_point")
    continue
  fi

  disk_pct="$(df -P "$mount_point" | awk 'NR == 2 {gsub(/%/, "", $5); print $5}')"
  if [[ ! "$disk_pct" =~ ^[0-9]+$ ]]; then
    alerts+=("WARNING: unable to parse disk usage for $mount_point")
    continue
  fi

  report_line "Disk: mount=$mount_point used=${disk_pct}%"
  check_threshold "Disk $mount_point" "$disk_pct" "$DISK_WARNING" "$DISK_CRITICAL"
done

if (("${#alerts[@]}" > 0)); then
  for alert in "${alerts[@]}"; do report_line "$alert"; done
else
  report_line "Status: OK - no thresholds exceeded"
fi
report_line "Monitoring completed."

if [[ "$DRY_RUN" == false ]]; then
  if mkdir -p "$(dirname -- "$LOG_FILE")" 2>/dev/null &&
     printf '%s\n' "${report[@]}" >> "$LOG_FILE" 2>/dev/null; then
    [[ "$VERBOSE" == true ]] && echo "Report appended to $LOG_FILE"
  else
    echo "Warning: unable to write log file: $LOG_FILE" >&2
  fi
fi

if (("${#alerts[@]}" > 0)) && [[ -n "$ALERT_EMAIL" ]]; then
  if command -v mail >/dev/null 2>&1; then
    printf '%s\n' "${alerts[@]}" | mail -s "Linux monitor alert: $host" "$ALERT_EMAIL" ||
      echo "Warning: email send failed; check mail relay configuration" >&2
  else
    echo "Email address configured but 'mail' command is not installed" >&2
  fi
fi

(("${#alerts[@]}" > 0)) && exit 2
exit 0
