#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Installs (or updates) Crossaint from this repository's latest release:
#   curl -fsSL https://github.com/Just-Rice/vorssaint-utils-macos13/releases/latest/download/install.sh | bash
# Puts Crossaint.app in /Applications, clears the download quarantine flag so
# macOS opens the ad hoc signed app without the "unidentified developer" block,
# and launches it.
set -euo pipefail

REPO="Just-Rice/vorssaint-utils-macos13"
APP="Crossaint"
DEST="/Applications"
URL="https://github.com/$REPO/releases/latest/download/$APP.zip"

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Crossaint only runs on macOS." >&2
    exit 1
fi
major="$(sw_vers -productVersion | cut -d. -f1)"
if (( major < 13 )); then
    echo "Crossaint needs macOS 13 Ventura or newer (this Mac has $(sw_vers -productVersion))." >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "▸ Downloading the latest Crossaint…"
curl -fL --progress-bar -o "$tmp/$APP.zip" "$URL"
ditto -x -k "$tmp/$APP.zip" "$tmp/unzipped"
if [[ ! -d "$tmp/unzipped/$APP.app" ]]; then
    echo "✗ The download did not contain $APP.app." >&2
    exit 1
fi

if pgrep -xq "$APP"; then
    echo "▸ Quitting the running Crossaint…"
    osascript -e "tell application \"$APP\" to quit" >/dev/null 2>&1 || true
    for _ in {1..10}; do pgrep -xq "$APP" || break; sleep 0.5; done
    pkill -x "$APP" 2>/dev/null || true
fi

SUDO=""
if [[ ! -w "$DEST" ]] || { [[ -e "$DEST/$APP.app" ]] && [[ ! -w "$DEST/$APP.app" ]]; }; then
    echo "▸ Applications needs your Mac password to install."
    SUDO="sudo"
fi

echo "▸ Installing into $DEST…"
$SUDO rm -rf "$DEST/$APP.app"
$SUDO ditto "$tmp/unzipped/$APP.app" "$DEST/$APP.app"
$SUDO xattr -dr com.apple.quarantine "$DEST/$APP.app" 2>/dev/null || true

open "$DEST/$APP.app"
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$DEST/$APP.app/Contents/Info.plist" 2>/dev/null || echo "")"
echo "✓ Crossaint ${version} is installed and running. Look for the croissant in your menu bar."
