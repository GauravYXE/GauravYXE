#!/usr/bin/env bash
set -Eeuo pipefail

if (( EUID != 0 )); then
  echo "Run the installer with sudo: sudo bash scripts/install.sh" >&2
  exit 1
fi

SOURCE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL_DIR="/opt/linux-server-monitor"
LOG_DIR="/var/log/linux-server-monitor"

install -d -m 0755 "$INSTALL_DIR/scripts" "$INSTALL_DIR/config" "$LOG_DIR"
install -m 0755 "$SOURCE_DIR/scripts/monitor.sh" "$INSTALL_DIR/scripts/monitor.sh"
install -m 0755 "$SOURCE_DIR/scripts/health-check.sh" "$INSTALL_DIR/scripts/health-check.sh"
install -m 0644 "$SOURCE_DIR/config/monitor.conf" "$INSTALL_DIR/config/monitor.conf"
install -m 0644 "$SOURCE_DIR/systemd/linux-monitor.service" /etc/systemd/system/linux-monitor.service
install -m 0644 "$SOURCE_DIR/systemd/linux-monitor.timer" /etc/systemd/system/linux-monitor.timer

touch "$LOG_DIR/monitor.log"
chmod 0640 "$LOG_DIR/monitor.log"

systemctl daemon-reload
systemctl enable --now linux-monitor.timer

echo "Linux Server Monitoring installed."
echo "Check timer: systemctl status linux-monitor.timer"
echo "View logs:   sudo tail -n 50 $LOG_DIR/monitor.log"
