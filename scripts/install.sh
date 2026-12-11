#!/bin/sh
# Builds a release Eddy.app, replaces /Applications/Eddy.app with it and launches it.
# Usage: scripts/install.sh
set -eu
cd "$(dirname "$0")/.."

scripts/build-app.sh release

# Quit any running Eddy (dev build or installed one) so only one owns the hotkey.
pkill -x Eddy || true

target="/Applications/Eddy.app"
rm -rf "$target"
cp -R Eddy.app "$target"
open "$target"

echo "Installed $target"
