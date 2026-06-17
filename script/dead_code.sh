#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v periphery >/dev/null 2>&1; then
  echo "periphery is not installed; dead-code scan skipped"
  echo "Install optional tools with: brew bundle --file=$ROOT_DIR/Brewfile --no-lock"
  exit 0
fi

if ! xcodebuild -version >/dev/null 2>&1; then
  echo "Full Xcode is not selected; periphery scan skipped"
  exit 0
fi

cd "$ROOT_DIR"
periphery scan --strict
