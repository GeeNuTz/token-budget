#!/usr/bin/env bash
# Installs the Token Budget widget for the current user.
# Writes only to ~/.local/share/plasma/plasmoids (KDE's per-user widget dir).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/.." && pwd)"
SRC="${HERE}/plasmoid/com.geenutz.tokenbudget"
COLLECTOR="${ROOT}/bin/collect.sh"
DEST="${HOME}/.local/share/plasma/plasmoids/com.geenutz.tokenbudget"

[ -f "${COLLECTOR}" ] || { echo "collector missing: ${COLLECTOR}"; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "${STAGE}"' EXIT
cp -r "${SRC}/." "${STAGE}/"
sed -i "s|@@COLLECTOR@@|${COLLECTOR}|" "${STAGE}/contents/ui/main.qml"

kpackagetool6 --type Plasma/Applet --install "${STAGE}" 2>/dev/null \
  || kpackagetool6 --type Plasma/Applet --upgrade "${STAGE}"

# The collector must run on its own: a widget only refreshes while it is on screen,
# and systemd does not inherit the shell PATH (that is how the timer died with status 127).
UNIT_DIR="${HOME}/.config/systemd/user"
mkdir -p "${UNIT_DIR}"
cat > "${UNIT_DIR}/token-budget-refresh.service" <<UNIT
[Unit]
Description=Refresh token-budget widget state

[Service]
Type=oneshot
ExecStart=${COLLECTOR}
Environment=PATH=/home/linuxbrew/.linuxbrew/bin:/usr/local/bin:/usr/bin:/bin
StandardOutput=null
UNIT
cat > "${UNIT_DIR}/token-budget-refresh.timer" <<'UNIT'
[Unit]
Description=Refresh the token widget every minute

[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
Unit=token-budget-refresh.service

[Install]
WantedBy=timers.target
UNIT
systemctl --user daemon-reload
systemctl --user enable --now token-budget-refresh.timer >/dev/null 2>&1 || true

echo "installed: ${DEST}"
echo "add it via: right-click desktop -> Add Widgets -> Token Budget"
