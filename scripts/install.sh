#!/bin/bash
# Installs Minccino from the latest GitHub release. No Xcode needed.
#
#   curl -fsSL https://raw.githubusercontent.com/Fralo/minccino/main/scripts/install.sh | bash
#
# Optional environment variables:
#   MINCCINO_VERSION  release tag to install, e.g. v0.1.0 (default: latest)
#   MINCCINO_DEST     folder to install into (default: /Applications)
set -euo pipefail

REPO="Fralo/minccino"
BUNDLE_ID="com.minccino.app"
DEST="${MINCCINO_DEST:-/Applications}"
VERSION="${MINCCINO_VERSION:-}"

fail() { echo "error: $*" >&2; exit 1; }

[ "$(uname)" = "Darwin" ] || fail "Minccino only runs on macOS."
major="$(sw_vers -productVersion | cut -d. -f1)"
[ "$major" -ge 14 ] || fail "Minccino needs macOS 14 or later (this is $(sw_vers -productVersion))."
[ -d "$DEST" ] && [ -w "$DEST" ] || fail "Cannot write to $DEST. Set MINCCINO_DEST to a folder you own, for example ~/Applications."

if [ -n "$VERSION" ]; then
  url="https://github.com/$REPO/releases/download/$VERSION/Minccino.zip"
else
  url="https://github.com/$REPO/releases/latest/download/Minccino.zip"
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "Downloading ${VERSION:-the latest release}..."
curl -fL --progress-bar -o "$tmp/Minccino.zip" "$url" || fail "Download failed: $url"
ditto -x -k "$tmp/Minccino.zip" "$tmp"
[ -d "$tmp/Minccino.app" ] || fail "The download did not contain Minccino.app."
codesign --verify --deep --strict "$tmp/Minccino.app" || fail "The downloaded app failed its signature check."

if pgrep -x Minccino >/dev/null; then
  echo "Quitting the running Minccino..."
  pkill -x Minccino || true
  sleep 1
fi

rm -rf "$DEST/Minccino.app"
ditto "$tmp/Minccino.app" "$DEST/Minccino.app"
xattr -dr com.apple.quarantine "$DEST/Minccino.app" 2>/dev/null || true

# Each release has a different signature, so an Accessibility grant given to an earlier
# version no longer applies. Clear it, or macOS shows it as enabled while still refusing.
tccutil reset Accessibility "$BUNDLE_ID" >/dev/null 2>&1 || true

open "$DEST/Minccino.app"

cat <<MSG

Minccino is installed in $DEST and running (look for its icon in the menu bar).

Next:
  1. Allow Minccino under System Settings > Privacy & Security > Accessibility.
  2. Select some text in any app and press Control-Option-P.

Minccino needs Claude Code installed and signed in: the 'claude' command must work in Terminal.
MSG
