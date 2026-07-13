# Blink Agent Guide

Blink is a SwiftPM-first native macOS app. Treat this repo as the source of truth; the old Electron/Stretchly tree is reference material only and should not be copied back in.

## Mental Model

- `Sources/BlinkCore` is platform-light app logic: AnkiConnect, card preparation, settings snapshots, retry queue, scheduler, and review session state.
- `Sources/BlinkNative` is macOS UI and AppKit interop: menu bar, settings window, dashboard, break panels, WebKit card rendering, notifications, login item handling.
- `Sources/BlinkCoreChecks` is the current fast test harness because this machine has Swift command-line tools but not full Xcode selected.
- `script/build_and_run.sh` owns app bundling and LaunchServices launch. Do not run the SwiftUI executable raw unless you are specifically diagnosing launch behavior.

## Default Commands

Run these from the repo root:

```bash
./script/check.sh
```

This is the canonical pre-commit gate. It checks the Swift package manifest, runs `swift-format` lint when available, builds the package, runs `BlinkCoreChecks`, validates the app bundle, and runs optional SwiftLint if installed.

```bash
./script/run.sh
```

Builds `dist/BlinkNative.app` and launches it as a bundled macOS app.

```bash
./script/smoke_app.sh
```

Launches Blink in test mode against the local AnkiConnect stub without touching real user settings, notifications, or break windows.

```bash
./script/reset_dev_state.sh
```

Stops the app and clears Blink development defaults plus the retry queue.

```bash
./script/dead_code.sh
```

Runs Periphery when installed and when full Xcode is selected. It skips cleanly on command-line-tools-only machines.

## Environment Knobs

The run script forwards these variables through `open --env`:

- `BLINK_TEST_MODE=1`: use isolated test defaults and test retry queue location.
- `BLINK_ANKI_ENDPOINT=http://127.0.0.1:18765`: point the app at a stub or real AnkiConnect.
- `BLINK_TEST_DECK="Blink Dev"`: seed the selected deck for test-mode launches.
- `BLINK_ENABLED=0`: start with scheduling disabled.
- `BLINK_RESET_TEST_STATE=1`: clear the test settings key before loading.
- `BLINK_DISABLE_BREAK_WINDOWS=1`: keep break overlays from appearing.
- `BLINK_DISABLE_NOTIFICATIONS=1`: suppress user notifications.
- `BLINK_BREAK_INTERVAL_MINUTES`, `BLINK_CARDS_PER_BREAK`, `BLINK_MAX_BREAK_SECONDS`, `BLINK_NOTIFICATION_LEAD_SECONDS`: deterministic scheduling settings for tests.
- `BLINK_AVOID_MEDIA_USE=0`: disable camera/mic active-call deferral for deterministic UI tests.

## App QA

- Prefer the stub server for agent-run smoke checks: `./script/smoke_app.sh`.
- For real Anki behavior, Anki must be open with AnkiConnect installed and listening on `127.0.0.1:8765`.
- Blink must not schedule card breaks until Anki is running, AnkiConnect responds with API version 6+, and a deck is selected.
- Accessibility identifiers use the `blink.<surface>.<control>` pattern. Add them to any new user-facing controls.
- Do not let automated checks trigger all-display break overlays unless the test explicitly needs that behavior.
- When checking card review behavior manually, verify Anki scheduling through AnkiConnect rather than reading Anki's database directly.

## Implementation Rules

- Keep domain logic in `BlinkCore` when it can compile without AppKit, SwiftUI, or WebKit.
- Keep AppKit escapes in `Sources/BlinkNative/Services` and make them narrow.
- Render Anki HTML in `WKWebView`; keep review controls native.
- Failed `answerCards` submissions must go through `ReviewRetryQueue`.
- Any copied code, assets, or behavior from Stretchly needs BSD-2 attribution. Prefer fresh Swift implementation.
- Use `swift format format --configuration .swift-format --recursive --in-place Package.swift Sources` before large Swift commits.

## Future Xcode Work

Once full Xcode is selected, add XCTest or Swift Testing targets and XCUIAutomation coverage. Keep `BlinkCoreChecks` until those tests are reliable in CI, then decide whether it remains as a fast smoke harness.
