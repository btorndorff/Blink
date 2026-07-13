import BlinkCore
import SwiftUI

struct SettingsView: View {
  @EnvironmentObject private var model: AppModel
  @State private var selectedTab: SettingsTab = .general

  var body: some View {
    VStack(spacing: 0) {
      Picker("Settings tab", selection: $selectedTab) {
        ForEach(SettingsTab.allCases) { tab in
          Text(tab.title).tag(tab)
        }
      }
      .pickerStyle(.segmented)
      .labelsHidden()
      .frame(width: 260)
      .padding(.top, 14)
      .padding(.bottom, 12)

      Divider()

      ScrollView {
        VStack(alignment: .leading, spacing: 22) {
          switch selectedTab {
          case .general:
            generalSettings
          case .anki:
            ankiSettings
          }
        }
        .frame(maxWidth: 560, alignment: .leading)
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .padding(.bottom, 34)
        .frame(maxWidth: .infinity, alignment: .top)
      }
      .scrollIndicators(.visible)
    }
    .frame(width: 640, height: 600)
  }

  private var settings: AppSettingsSnapshot {
    model.settingsStore.settings
  }

  private var generalSettings: some View {
    VStack(alignment: .leading, spacing: 22) {
      SettingsSection("Schedule") {
        Toggle("Enable Blink breaks", isOn: binding(\.isEnabled))
          .accessibilityIdentifier("blink.settings.enableBreaks")

        settingsRow("Interval") {
          Stepper(
            "Every \(settings.breakIntervalMinutes) minutes",
            value: intBinding(\.breakIntervalMinutes, range: 1...240),
            in: 1...240
          )
          .accessibilityIdentifier("blink.settings.breakInterval")
        }

        settingsRow("Notification") {
          Stepper(
            "\(settings.notificationLeadSeconds) seconds before",
            value: intBinding(\.notificationLeadSeconds, range: 0...300),
            in: 0...300,
            step: 5
          )
          .accessibilityIdentifier("blink.settings.notificationLead")
        }

        settingsRow("Snooze") {
          Stepper(
            "\(settings.snoozeMinutes) minutes",
            value: intBinding(\.snoozeMinutes, range: 1...60),
            in: 1...60
          )
          .accessibilityIdentifier("blink.settings.snooze")
        }
      }

      SettingsSection("Mac") {
        Toggle("Start at login", isOn: binding(\.startAtLogin))
          .accessibilityIdentifier("blink.settings.startAtLogin")

        Text("Start at login requires a bundled, signed app build.")
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(.leading, 2)
      }

      SettingsSection("Meeting Detection") {
        Toggle("Avoid breaks while camera or microphone is active", isOn: binding(\.avoidBreaksDuringMediaUse))
          .accessibilityIdentifier("blink.settings.avoidMediaUse")

        Text(model.mediaActivity.statusText)
          .font(.caption)
          .foregroundStyle(model.mediaActivity.isActive ? .orange : .secondary)
          .padding(.leading, 2)
      }
    }
  }

  private var ankiSettings: some View {
    VStack(alignment: .leading, spacing: 22) {
      AnkiSetupView()

      SettingsSection("Anki") {
        settingsRow("Deck") {
          Picker("Deck", selection: binding(\.selectedDeck)) {
            Text("Select a deck").tag("")
            ForEach(model.decks, id: \.self) { deck in
              Text(deck).tag(deck)
            }
            if !settings.selectedDeck.isEmpty && !model.decks.contains(settings.selectedDeck) {
              Text(settings.selectedDeck).tag(settings.selectedDeck)
            }
          }
          .labelsHidden()
          .frame(maxWidth: .infinity)
          .accessibilityIdentifier("blink.settings.deckPicker")
        }

        settingsRow("") {
          HStack(spacing: 8) {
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
        }

        settingsRow("") {
          Text(model.connectionStatus)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }

      SettingsSection("Reviews") {
        settingsRow("Cards per break") {
          Stepper(
            "\(settings.cardsPerBreak)",
            value: intBinding(\.cardsPerBreak, range: 1...10),
            in: 1...10
          )
          .accessibilityIdentifier("blink.settings.cardsPerBreak")
        }

        settingsRow("Max duration") {
          Stepper(
            "\(settings.maxBreakDurationSeconds) seconds",
            value: intBinding(\.maxBreakDurationSeconds, range: 30...600),
            in: 30...600,
            step: 15
          )
          .accessibilityIdentifier("blink.settings.maxBreakDuration")
        }

        settingsRow("Fallback") {
          Picker("When no cards are due", selection: fallbackBinding) {
            ForEach(FallbackMode.allCases) { mode in
              Text(mode.title).tag(mode)
            }
          }
          .labelsHidden()
          .accessibilityIdentifier("blink.settings.fallbackMode")
        }
      }
    }
  }

  private func settingsRow<Content: View>(
    _ title: String,
    @ViewBuilder content: () -> Content
  ) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 16) {
      Text(title)
        .foregroundStyle(.secondary)
        .frame(width: 130, alignment: .trailing)
        .opacity(title.isEmpty ? 0 : 1)

      content()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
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

private enum SettingsTab: String, CaseIterable, Identifiable {
  case general
  case anki

  var id: Self { self }

  var title: String {
    switch self {
    case .general:
      return "General"
    case .anki:
      return "Anki"
    }
  }
}

private struct SettingsSection<Content: View>: View {
  private let title: String
  private let content: Content

  init(_ title: String, @ViewBuilder content: () -> Content) {
    self.title = title
    self.content = content()
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(title)
        .font(.headline)

      VStack(alignment: .leading, spacing: 10) {
        content
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}
