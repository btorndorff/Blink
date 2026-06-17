import BlinkCore
import SwiftUI

struct SettingsView: View {
  @EnvironmentObject private var model: AppModel

  var body: some View {
    TabView {
      Form {
        Section("Schedule") {
          Toggle("Enable Blink breaks", isOn: binding(\.isEnabled))
            .accessibilityIdentifier("blink.settings.enableBreaks")

          Stepper(
            "Break every \(settings.breakIntervalMinutes) minutes",
            value: intBinding(\.breakIntervalMinutes, range: 1...240),
            in: 1...240
          )
          .accessibilityIdentifier("blink.settings.breakInterval")

          Stepper(
            "Notify \(settings.notificationLeadSeconds) seconds before",
            value: intBinding(\.notificationLeadSeconds, range: 0...300),
            in: 0...300,
            step: 5
          )
          .accessibilityIdentifier("blink.settings.notificationLead")

          Stepper(
            "Snooze for \(settings.snoozeMinutes) minutes",
            value: intBinding(\.snoozeMinutes, range: 1...60),
            in: 1...60
          )
          .accessibilityIdentifier("blink.settings.snooze")
        }

        Section("Mac") {
          Toggle("Start at login", isOn: binding(\.startAtLogin))
            .accessibilityIdentifier("blink.settings.startAtLogin")
          Text("Start at login requires a bundled, signed app build.")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
      .tabItem {
        Label("General", systemImage: "gearshape")
      }

      Form {
        Section("Anki") {
          Picker("Deck", selection: binding(\.selectedDeck)) {
            Text("Select a deck").tag("")
            ForEach(model.decks, id: \.self) { deck in
              Text(deck).tag(deck)
            }
            if !settings.selectedDeck.isEmpty && !model.decks.contains(settings.selectedDeck) {
              Text(settings.selectedDeck).tag(settings.selectedDeck)
            }
          }
          .accessibilityIdentifier("blink.settings.deckPicker")

          HStack {
            Button("Refresh Decks") {
              Task { await model.refreshDecks() }
            }
            .accessibilityIdentifier("blink.settings.refreshDecks")
            Button("Test Connection") {
              Task { await model.testConnection() }
            }
            .accessibilityIdentifier("blink.settings.testConnection")
            Button("Open Anki") {
              model.openAnki()
            }
            .accessibilityIdentifier("blink.settings.openAnki")
          }

          Text(model.connectionStatus)
            .font(.caption)
            .foregroundStyle(.secondary)
        }

        Section("Reviews") {
          Stepper(
            "Cards per break: \(settings.cardsPerBreak)",
            value: intBinding(\.cardsPerBreak, range: 1...10),
            in: 1...10
          )
          .accessibilityIdentifier("blink.settings.cardsPerBreak")

          Stepper(
            "Max break duration: \(settings.maxBreakDurationSeconds) seconds",
            value: intBinding(\.maxBreakDurationSeconds, range: 30...600),
            in: 30...600,
            step: 15
          )
          .accessibilityIdentifier("blink.settings.maxBreakDuration")

          Picker("When no cards are due", selection: fallbackBinding) {
            ForEach(FallbackMode.allCases) { mode in
              Text(mode.title).tag(mode)
            }
          }
          .accessibilityIdentifier("blink.settings.fallbackMode")
        }
      }
      .tabItem {
        Label("Anki", systemImage: "rectangle.stack")
      }
    }
    .padding(20)
    .frame(width: 560, height: 390)
  }

  private var settings: AppSettingsSnapshot {
    model.settingsStore.settings
  }

  private func binding<Value>(_ keyPath: WritableKeyPath<AppSettingsSnapshot, Value>) -> Binding<Value> {
    Binding(
      get: { model.settingsStore.settings[keyPath: keyPath] },
      set: { newValue in
        model.updateSettings { settings in
          settings[keyPath: keyPath] = newValue
        }
      }
    )
  }

  private func intBinding(
    _ keyPath: WritableKeyPath<AppSettingsSnapshot, Int>,
    range: ClosedRange<Int>
  ) -> Binding<Int> {
    Binding(
      get: { model.settingsStore.settings[keyPath: keyPath] },
      set: { newValue in
        model.updateSettings { settings in
          settings[keyPath: keyPath] = min(range.upperBound, max(range.lowerBound, newValue))
        }
      }
    )
  }

  private var fallbackBinding: Binding<FallbackMode> {
    Binding(
      get: { model.settingsStore.settings.fallbackMode },
      set: { newValue in
        model.updateSettings { settings in
          settings.fallbackMode = newValue
        }
      }
    )
  }
}
