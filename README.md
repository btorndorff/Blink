# Blink

Blink is a native macOS menu-bar app that turns screen breaks into short Anki review sessions.

It connects to Anki through AnkiConnect, pulls cards from a selected deck, shows the cards in a native break overlay, and submits real Anki ratings so reviewed cards update their schedule.

## Requirements

- macOS 13 or newer
- Swift 6-compatible command-line tools
- Anki with the AnkiConnect add-on installed and running

## Run

```bash
./script/build_and_run.sh
```

The app launches as a normal macOS app during development and also exposes a menu-bar item for quick actions.

## Check

```bash
swift build
swift run BlinkCoreChecks
```

`BlinkCoreChecks` covers the AnkiConnect client, media preparation, rating submission, retry queue, scheduler transitions, and review session behavior without requiring XCTest.
