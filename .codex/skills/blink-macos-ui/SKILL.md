---
name: blink-macos-ui
description: Work on Blink's native macOS UI, menu bar, settings window, break overlays, WebKit card rendering, and AppKit interop.
---

# Blink macOS UI

Use this skill when changing `Sources/BlinkNative`.

## Workflow

1. Keep the primary app entrypoint package-first and launch through `./script/run.sh`.
2. Use SwiftUI for ordinary views and small AppKit service objects for windows, panels, and system integration.
3. Add accessibility identifiers for new controls using `blink.<surface>.<control>`.
4. Keep native controls outside `WKWebView`; card HTML belongs inside WebKit only.
5. Run `./script/smoke_app.sh` for launch checks that should not disturb the user.

## Break Windows

- `BreakWindowController` owns all-display panels and keyboard interception.
- Test runs should use `BLINK_DISABLE_BREAK_WINDOWS=1` unless explicitly validating overlays.
- Primary display hosts review controls; secondary displays should remain quiet eye-rest panels.
