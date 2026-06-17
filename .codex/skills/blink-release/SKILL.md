---
name: blink-release
description: Prepare Blink for signed macOS distribution, packaging, notarization, and release checks.
---

# Blink Release

Use this skill for packaging and distribution work.

## Current State

Blink is a SwiftPM app-bundle build in `dist/BlinkNative.app`. It is suitable for local development, not end-user distribution.

## Release Checklist

1. Select full Xcode with `xcode-select`.
2. Add a stable bundle identifier, icon asset, versioning, and entitlements.
3. Decide whether to keep SwiftPM bundle scripting or add an Xcode project for signing/archive workflows.
4. Code sign with hardened runtime.
5. Notarize and staple the app or disk image.
6. Validate first launch, AnkiConnect access, login item behavior, and notification permission prompts on a clean macOS user account.
