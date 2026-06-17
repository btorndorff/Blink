---
name: blink-core
description: Work on Blink domain logic such as AnkiConnect, card preparation, retry queue persistence, scheduler transitions, and review sessions.
---

# Blink Core

Use this skill when changing `Sources/BlinkCore`.

## Workflow

1. Keep code free of AppKit, SwiftUI, and WebKit unless the boundary genuinely changed.
2. Add or update `BlinkCoreChecks` coverage for scheduler, AnkiConnect, retry queue, or review-session behavior.
3. Use a mocked `URLSession` or `script/anki_stub_server.py`; do not require live Anki for core checks.
4. Run `./script/check.sh` before handing work back.

## Contracts

- AnkiConnect calls use version `6`.
- Deck queries must quote and escape selected deck names.
- Card preparation inlines local media when available and strips unsupported Anki TTS placeholders.
- Real rating submissions use `answerCards`; failed submissions are persisted through `ReviewRetryQueue`.
