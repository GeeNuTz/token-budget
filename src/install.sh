#!/usr/bin/env bash
# Installs the Token Budget widget for the current user.
# Writes only to ~/.local/share/plasma/plasmoids (KDE's per-user widget dir).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/.." && pwd)"
SRC="${HERE}/plasmoid/com.geenutz.tokenbudget"
COLLECTOR="${ROOT}/src/collect.mjs"
DEST="${HOME}/.local/share/plasma/plasmoids/com.geenutz.tokenbudget"

[ -f "${COLLECTOR}" ] || { echo "collector missing: ${COLLECTOR}"; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "${STAGE}"' EXIT
cp -r "${SRC}/." "${STAGE}/"
sed -i "s|@@COLLECTOR@@|node ${COLLECTOR}|" "${STAGE}/contents/ui/main.qml"

kpackagetool6 --type Plasma/Applet --install "${STAGE}" 2>/dev/null \
  || kpackagetool6 --type Plasma/Applet --upgrade "${STAGE}"

echo "installed: ${DEST}"
echo "add it via: right-click desktop -> Add Widgets -> Token Budget"
