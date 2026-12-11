# Architecture

## Execution flow

1. The systemd timer triggers the oneshot service every five minutes.
2. The service runs the Bash monitoring script.
3. The script loads configuration and validates thresholds.
4. It reads Linux load average, memory usage and filesystem usage.
5. Metrics are compared with warning and critical thresholds.
6. A timestamped report is printed and appended to the configured log.
7. If configured, the script attempts to email any warning/critical alerts.
8. The script exits with status 0 (healthy), 2 (threshold crossed) or 1 (configuration/runtime failure).

## Metrics

- **CPU load pressure:** one-minute load average divided by available CPU cores, multiplied by 100. This is not direct CPU utilization.
- **Memory:** used bytes divided by total memory bytes from `free`.
- **Disk:** percentage used for each configured mount point from `df`.

## Alert severity

- OK: no configured threshold is crossed.
- WARNING: one or more metrics meet or exceed their warning threshold.
- CRITICAL: one or more metrics meet or exceed their critical threshold.

Critical severity takes precedence for each metric. The tool reports conditions but does not automatically remediate them.
