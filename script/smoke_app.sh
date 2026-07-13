#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="BlinkNative"
STUB_PORT="${BLINK_SMOKE_STUB_PORT:-18765}"
STUB_URL="http://127.0.0.1:$STUB_PORT"
STUB_PID=""

cleanup() {
  pkill -x "$APP_NAME" >/dev/null 2>&1 || true
  if [[ -n "$STUB_PID" ]]; then
    kill "$STUB_PID" >/dev/null 2>&1 || true
    wait "$STUB_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

if [[ "${BLINK_SMOKE_START_STUB:-1}" == "1" ]]; then
  python3 "$ROOT_DIR/script/anki_stub_server.py" --port "$STUB_PORT" >/tmp/blink-anki-stub.log 2>&1 &
  STUB_PID="$!"
  sleep 0.5
fi

BLINK_TEST_MODE=1 \
BLINK_RESET_TEST_STATE=1 \
BLINK_DISABLE_NOTIFICATIONS=1 \
BLINK_DISABLE_BREAK_WINDOWS=1 \
BLINK_ANKI_ENDPOINT="${BLINK_ANKI_ENDPOINT:-$STUB_URL}" \
BLINK_TEST_DECK="${BLINK_TEST_DECK:-Blink Dev}" \
BLINK_ENABLED="${BLINK_ENABLED:-0}" \
BLINK_AVOID_MEDIA_USE="${BLINK_AVOID_MEDIA_USE:-0}" \
"$ROOT_DIR/script/build_and_run.sh" --verify

pgrep -x "$APP_NAME" >/dev/null
echo "Smoke launch ok"
