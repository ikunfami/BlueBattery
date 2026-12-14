#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

swift build -c release
BIN_PATH="$(swift build -c release --show-bin-path)"
APP="$ROOT/BlueBattery.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_PATH/BlueBattery" "$APP/Contents/MacOS/BlueBattery"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
chmod +x "$APP/Contents/MacOS/BlueBattery"

WIDGET="$APP/Contents/PlugIns/BlueBatteryWidget.appex"
mkdir -p "$WIDGET/Contents/MacOS"
cp "$BIN_PATH/BlueBatteryWidget" "$WIDGET/Contents/MacOS/BlueBatteryWidget"
cp "$ROOT/Resources/WidgetInfo.plist" "$WIDGET/Contents/Info.plist"
chmod +x "$WIDGET/Contents/MacOS/BlueBatteryWidget"
codesign --force --entitlements "$ROOT/Resources/Widget.entitlements" --sign - "$WIDGET"
codesign --force --sign - "$APP"

printf '%s\n' "$APP"
