import SwiftUI

struct DashboardView: View {
  @EnvironmentObject private var model: AppModel

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack {
        Image(systemName: model.menuBarSystemImage)
          .font(.system(size: 32))
          .foregroundStyle(.tint)

        VStack(alignment: .leading, spacing: 4) {
          Text("Blink")
            .font(.title2.weight(.semibold))
          Text(model.statusLine)
            .foregroundStyle(.secondary)
        }

        Spacer()
      }

      if let deck = selectedDeck {
        Label(deck, systemImage: "rectangle.stack")
          .foregroundStyle(.secondary)
      } else {
        Label("Choose an Anki deck in Settings", systemImage: "rectangle.stack.badge.plus")
          .foregroundStyle(.secondary)
      }

      HStack(spacing: 10) {
        Button {
          model.startBreakNow()
        } label: {
          Label("Start Break", systemImage: "play.fill")
        }
        .buttonStyle(.borderedProminent)

        Button {
          model.openSettings()
        } label: {
          Label("Settings", systemImage: "gearshape")
        }

        Button {
          Task { await model.refreshDecks() }
        } label: {
          Label("Refresh", systemImage: "arrow.clockwise")
        }
      }

      Text("The menu-bar item is still available for quick pause, start, and settings actions.")
        .font(.caption)
        .foregroundStyle(.tertiary)
    }
    .padding(24)
  }

  private var selectedDeck: String? {
    let deck = model.settingsStore.settings.selectedDeck.trimmingCharacters(in: .whitespacesAndNewlines)
    return deck.isEmpty ? nil : deck
  }
}
