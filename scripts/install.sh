#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export BOARD_HOME="${BOARD_HOME:?Set BOARD_HOME first}"
[[ "$PWD$BOARD_HOME" != *" "* ]]
bash scripts/build.sh local-check
units="$HOME/.config/systemd/user"
mkdir -p "$units"
cat > "$units/atk-rk3568.service" <<EOF
[Unit]
Description=Process RK3568 owner dispatches
[Service]
Type=oneshot
Environment=BOARD_HOME=$BOARD_HOME
ExecStart=/usr/bin/python3 -u $PWD/scripts/listen.py
TimeoutStartSec=infinity
UMask=0022
EOF
cat > "$units/atk-rk3568.timer" <<EOF
[Unit]
Description=Check for RK3568 requests
[Timer]
OnStartupSec=30s
OnUnitInactiveSec=2min
AccuracySec=5s
[Install]
WantedBy=timers.target
EOF
systemctl --user daemon-reload
systemctl --user enable --now atk-rk3568.timer
