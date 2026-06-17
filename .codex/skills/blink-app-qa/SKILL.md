---
name: blink-app-qa
description: Verify Blink app behavior with local scripts, the AnkiConnect stub, real AnkiConnect checks, and future XCUIAutomation.
---

# Blink App QA

Use this skill when testing or debugging Blink end to end.

## Fast Path

```bash
./script/check.sh
./script/smoke_app.sh
```

`smoke_app.sh` launches with isolated test defaults and a local AnkiConnect stub.

## Real Anki Path

1. Open Anki with AnkiConnect installed.
2. Launch Blink normally with `./script/run.sh`.
3. Select a deck in Settings.
4. Start a break and review cards.
5. Verify schedules with AnkiConnect `cardsInfo` or review data exposed through AnkiConnect. Do not inspect Anki's database directly.

## Failure Classes

- Build failure: package or compiler issue.
- Launch failure: app bundle, Info.plist, LaunchServices, activation policy, or signing issue.
- Anki failure: endpoint unreachable, selected deck missing, no due cards, or RPC error.
- Overlay failure: AppKit panel level, Spaces behavior, focus, or keyboard monitor issue.
