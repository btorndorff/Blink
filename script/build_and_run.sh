#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-run}"
APP_NAME="BlinkNative"
BUNDLE_ID="com.blink.native"
MIN_SYSTEM_VERSION="13.0"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGE_DIR="$ROOT_DIR"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
APP_CONTENTS="$APP_BUNDLE/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_BINARY="$APP_MACOS/$APP_NAME"
INFO_PLIST="$APP_CONTENTS/Info.plist"

usage() {
  cat >&2 <<USAGE
usage: $0 [run|--bundle-only|--debug|--logs|--telemetry|--verify]

Environment forwarded to the launched app:
  BLINK_TEST_MODE
  BLINK_ANKI_ENDPOINT
  BLINK_TEST_DECK
  BLINK_ENABLED
  BLINK_RESET_TEST_STATE
  BLINK_DISABLE_BREAK_WINDOWS
  BLINK_DISABLE_NOTIFICATIONS
  BLINK_BREAK_INTERVAL_MINUTES
  BLINK_CARDS_PER_BREAK
  BLINK_MAX_BREAK_SECONDS
  BLINK_NOTIFICATION_LEAD_SECONDS
  BLINK_AVOID_MEDIA_USE
USAGE
}

pkill -x "$APP_NAME" >/dev/null 2>&1 || true

swift build --package-path "$PACKAGE_DIR"
BUILD_BINARY="$(swift build --package-path "$PACKAGE_DIR" --show-bin-path)/$APP_NAME"

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_MACOS"
cp "$BUILD_BINARY" "$APP_BINARY"
chmod +x "$APP_BINARY"

cat >"$INFO_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleName</key>
  <string>Blink</string>
  <key>CFBundleDisplayName</key>
  <string>Blink</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>$MIN_SYSTEM_VERSION</string>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
  <key>NSCameraUsageDescription</key>
  <string>Blink checks whether your camera is already active so it can avoid interrupting meetings.</string>
  <key>NSMicrophoneUsageDescription</key>
  <string>Blink checks whether your microphone is already active so it can avoid interrupting meetings.</string>
</dict>
</plist>
PLIST

OPEN_ENV_ARGS=()
add_open_env() {
  local name="$1"
  if [[ -n "${!name-}" ]]; then
    OPEN_ENV_ARGS+=(--env "$name=${!name}")
  fi
}

add_open_env BLINK_TEST_MODE
add_open_env BLINK_ANKI_ENDPOINT
add_open_env BLINK_TEST_DECK
add_open_env BLINK_ENABLED
add_open_env BLINK_RESET_TEST_STATE
add_open_env BLINK_DISABLE_BREAK_WINDOWS
add_open_env BLINK_DISABLE_NOTIFICATIONS
add_open_env BLINK_BREAK_INTERVAL_MINUTES
add_open_env BLINK_CARDS_PER_BREAK
add_open_env BLINK_MAX_BREAK_SECONDS
add_open_env BLINK_NOTIFICATION_LEAD_SECONDS
add_open_env BLINK_AVOID_MEDIA_USE

open_app() {
  if ((${#OPEN_ENV_ARGS[@]} > 0)); then
    /usr/bin/open -n "${OPEN_ENV_ARGS[@]}" "$APP_BUNDLE"
  else
    /usr/bin/open -n "$APP_BUNDLE"
  fi
}

case "$MODE" in
  run)
    open_app
    ;;
  --bundle-only|bundle-only)
    /usr/bin/plutil -lint "$INFO_PLIST" >/dev/null
    echo "Built $APP_BUNDLE"
    ;;
  --debug|debug)
    lldb -- "$APP_BINARY"
    ;;
  --logs|logs)
    open_app
    /usr/bin/log stream --info --style compact --predicate "process == \"$APP_NAME\""
    ;;
  --telemetry|telemetry)
    open_app
    /usr/bin/log stream --info --style compact --predicate "subsystem == \"$BUNDLE_ID\""
    ;;
  --verify|verify)
    open_app
    sleep 2
    pgrep -x "$APP_NAME" >/dev/null
    ;;
  *)
    usage
    exit 2
    ;;
esac
