#!/usr/bin/env bash
# One-time setup on the server, as root: deploy/install.sh
set -euo pipefail
cd "$(dirname "$0")"
install -m 644 mrox-rust.service mrox-update.service mrox-update.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now mrox-rust.service mrox-update.timer
systemctl list-timers mrox-update.timer --no-pager
