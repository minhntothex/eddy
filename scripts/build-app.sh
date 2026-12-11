#!/bin/sh
# Builds Eddy and wraps the binary into Eddy.app, signed ad-hoc.
# Usage: scripts/build-app.sh [debug|release]   (default: debug)
set -eu
cd "$(dirname "$0")/.."

config="${1:-debug}"
# Own scratch path: the editor's sourcekit-lsp also builds into .build and can leave stale objects there.
scratch=".build/app"
swift build -c "$config" --scratch-path "$scratch"
bin_dir="$(swift build -c "$config" --scratch-path "$scratch" --show-bin-path)"

app="Eddy.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$bin_dir/Eddy" "$app/Contents/MacOS/Eddy"
cp Support/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"

echo "Built $app ($config)"
