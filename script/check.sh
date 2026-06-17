#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

section() {
  printf '\n==> %s\n' "$1"
}

section "Swift package manifest"
swift package --package-path "$ROOT_DIR" describe --type json >/dev/null
swift package --package-path "$ROOT_DIR" show-executables >/dev/null

section "swift-format lint"
if swift format --version >/dev/null 2>&1; then
  if swift format dump-configuration --effective --configuration "$ROOT_DIR/.swift-format" >/dev/null 2>&1; then
    swift format lint \
      --configuration "$ROOT_DIR/.swift-format" \
      --recursive \
      --strict \
      "$ROOT_DIR/Package.swift" \
      "$ROOT_DIR/Sources"
  else
    echo "swift-format could not parse .swift-format with this toolchain; using defaults"
    swift format lint \
      --recursive \
      --strict \
      "$ROOT_DIR/Package.swift" \
      "$ROOT_DIR/Sources"
  fi
else
  echo "swift format is unavailable; skipping formatting lint"
fi

section "Swift build"
swift build --package-path "$ROOT_DIR"

section "Core checks"
swift run --package-path "$ROOT_DIR" BlinkCoreChecks

section "App bundle"
"$ROOT_DIR/script/build_and_run.sh" --bundle-only

section "Optional SwiftLint"
if command -v swiftlint >/dev/null 2>&1; then
  swiftlint --config "$ROOT_DIR/.swiftlint.yml" --strict
else
  echo "swiftlint is not installed; optional lint skipped"
fi

if [[ "${BLINK_RUN_SMOKE:-0}" == "1" ]]; then
  section "Smoke app"
  "$ROOT_DIR/script/smoke_app.sh"
fi

section "Done"
