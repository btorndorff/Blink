#!/usr/bin/env bash
set -euo pipefail

APP_NAME="BlinkNative"

pkill -x "$APP_NAME" >/dev/null 2>&1 || true
defaults delete com.blink.native BlinkNative.AppSettings >/dev/null 2>&1 || true
defaults delete com.blink.native.test BlinkNative.AppSettings >/dev/null 2>&1 || true
rm -rf "$HOME/Library/Application Support/BlinkNative"
rm -rf "$TMPDIR/BlinkNativeTest"

echo "Blink development state reset"
