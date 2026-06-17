# Blink

Blink is a native macOS menu-bar app that turns screen breaks into short Anki review sessions.

It connects to Anki through AnkiConnect, pulls cards from a selected deck, shows the cards in a native break overlay, and submits real Anki ratings so reviewed cards update their schedule.

## Requirements

- macOS 13 or newer
- Swift 6-compatible command-line tools
- Anki with the AnkiConnect add-on installed and running

## Run

```bash
./script/run.sh
```

The app launches as a normal macOS app during development and also exposes a menu-bar item for quick actions.

## Check

```bash
./script/check.sh
```

`BlinkCoreChecks` covers the AnkiConnect client, media preparation, rating submission, retry queue, scheduler transitions, and review session behavior without requiring XCTest.

## Smoke Test

```bash
./script/smoke_app.sh
```

The smoke script starts a local AnkiConnect stub, launches Blink in isolated test mode, suppresses notifications and full-screen break windows, and verifies the app process starts from the bundled app.

## Agent Setup

Start with [AGENTS.md](AGENTS.md). Optional local tools can be installed with:

```bash
brew bundle --file=Brewfile --no-lock
```
