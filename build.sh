#!/bin/bash
# Builds Mug.app into ./build. Pass "run" to (re)launch it afterwards.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/Mug.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp ".build/release/Mug" "$APP/Contents/MacOS/Mug"
cp "Info.plist" "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "run" ]]; then
    pkill -x Mug 2>/dev/null || true
    open "$APP"
fi
