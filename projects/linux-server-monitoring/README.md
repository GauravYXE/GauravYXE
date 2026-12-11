# Linux Server Monitoring

A Bash-based monitoring tool for Ubuntu/Linux servers. It checks CPU load pressure, memory usage and filesystem usage, compares each metric with configurable thresholds, writes timestamped logs and can send optional email alerts.

This is a hands-on Linux operations project covering shell scripting, process/system inspection, threshold-based alerts, logging and scheduled execution with systemd.

## Features

- Monitor 1-minute system load normalized by CPU core count.
- Monitor used memory and configured filesystem mount points.
- Configurable warning and critical thresholds.
- Timestamped log output.
- Optional email notifications (requires a working mail command and SMTP/MTA configuration).
- Scheduled execution through a systemd service and timer.
- Dependency/host health check and basic tests.
- Dry-run mode for checking output without writing to the log.

## Repository layout

```text
linux-server-monitoring/
├── README.md
├── config/
│   └── monitor.conf
├── docs/
│   ├── architecture.md
│   ├── sample-output.log
│   └── troubleshooting.md
├── scripts/
│   ├── health-check.sh
│   ├── install.sh
│   └── monitor.sh
├── systemd/
│   ├── linux-monitor.service
│   └── linux-monitor.timer
└── tests/
    └── test-monitor.sh
```

## Requirements

- Ubuntu 22.04 LTS or newer.
- Bash.
- Standard Linux utilities: `awk`, `df`, `free`, `date`, `uptime`, `nproc`.
- systemd for scheduled execution.
- Optional: `mail` plus a configured mail transfer agent or SMTP relay for email alerts.

## Run it manually

From this project directory:

```bash
bash scripts/health-check.sh
bash scripts/monitor.sh --config "$PWD/config/monitor.conf" --dry-run
```

For persistent logging, choose a log path that your user can write to in `config/monitor.conf`. The default path is under `/var/log`, which normally requires elevated permissions.

## Configuration

Edit `config/monitor.conf`:

```bash
CPU_WARNING=70
CPU_CRITICAL=90
MEMORY_WARNING=75
MEMORY_CRITICAL=90
DISK_WARNING=80
DISK_CRITICAL=95
FILESYSTEMS=("/")
LOG_FILE="/var/log/linux-server-monitor/monitor.log"
ALERT_EMAIL=""
```

Thresholds are integer percentages from 0 to 100. The default CPU metric is **normalized 1-minute load**, calculated as:

```text
(1-minute load average / available CPU cores) × 100
```

This is a load-pressure indicator, not a direct measurement of CPU busy percentage. For example, a normalized value around 100 means the one-minute load is roughly equal to the number of available CPU cores.

Memory usage is calculated from used/total memory reported by `free`. Disk usage is the percentage used for each configured mount point.

## Install scheduled monitoring with systemd

Review the scripts and service definitions, then run:

```bash
sudo bash scripts/install.sh
```

The installer copies the monitor to `/opt/linux-server-monitor`, creates the log directory, installs a oneshot service and enables a timer that runs every five minutes.

Check the timer and service:

```bash
systemctl list-timers --all | grep linux-monitor
systemctl status linux-monitor.timer
sudo systemctl start linux-monitor.service
sudo journalctl -u linux-monitor.service -n 50 --no-pager
sudo tail -n 50 /var/log/linux-server-monitor/monitor.log
```

To stop scheduled checks:

```bash
sudo systemctl disable --now linux-monitor.timer
```

## Email alerts

Set `ALERT_EMAIL` in the configuration. Email is attempted only when a threshold is crossed. This project does not configure an SMTP server. Install and configure a mail transfer agent or SMTP relay separately, and verify that the host can send mail before relying on notifications.

## Tests

Run:

```bash
bash tests/test-monitor.sh
```

The tests check shell syntax, a manual monitoring run, log creation and dry-run output.

## Security and operational notes

- The monitor reads system metrics; it does not automatically restart services, delete files or change system configuration.
- The systemd example runs as root to write to the protected log directory. For production, consider a dedicated unprivileged service account and grant it only the permissions it needs.
- Keep real host logs and sensitive configuration out of Git.
- Tune thresholds for the host's workload to avoid noisy alerts.
- This is a learning project, not a replacement for a production monitoring stack such as Prometheus, node_exporter, Grafana and Alertmanager.

## Skills demonstrated

Linux administration, Bash scripting, arrays and functions, command-line monitoring, `/proc`, `free`, `df`, `uptime`, logging, exit codes, threshold-based alerting, systemd services and timers, basic testing and operational documentation.

## Resume bullet

After running and validating this project on Ubuntu:

> Built a Bash-based Linux server monitoring tool to track normalized CPU load, memory and filesystem utilization, apply configurable alert thresholds, maintain timestamped logs and schedule recurring health checks with systemd.

