# Troubleshooting

## Permission denied when writing the log

The default log file is under `/var/log`. Run the installed service with the supplied systemd unit or set `LOG_FILE` in the config to a location your user can write to.

## Timer is not active

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now linux-monitor.timer
systemctl list-timers --all | grep linux-monitor
systemctl status linux-monitor.timer
```

## Inspect service output

```bash
sudo journalctl -u linux-monitor.service -n 100 --no-pager
sudo tail -n 100 /var/log/linux-server-monitor/monitor.log
```

## Email alerts are not arriving

The project does not configure SMTP. Install/configure a mail transfer agent or SMTP relay, verify that the `mail` command can send a test message, and then set `ALERT_EMAIL` in the config.

## CPU metric looks high

The CPU indicator is normalized load average, not CPU busy percentage. It can include tasks waiting for CPU or I/O. Review the workload and number of CPU cores before adjusting thresholds.
