#!/bin/sh
# Builds Eddy and wraps the binary into Eddy.app, signed ad-hoc.
# Usage: scripts/build-app.sh [debug|release]   (default: debug)
set -eu
cd "$(dirname "$0")/.."

config="${1:-debug}"
swift build -c "$config"
bin_dir="$(swift build -c "$config" --show-bin-path)"

app="Eddy.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$bin_dir/Eddy" "$app/Contents/MacOS/Eddy"
cp Support/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"

echo "Built $app ($config)"
