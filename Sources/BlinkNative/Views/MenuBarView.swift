import BlinkCore
import SwiftUI

struct MenuBarView: View {
  @EnvironmentObject private var model: AppModel

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(model.statusLine)
        .font(.headline)

      if model.isPreparingCards {
        Label("Preparing cards", systemImage: "arrow.triangle.2.circlepath")
      } else if let bundle = model.pendingBundle, !bundle.cards.isEmpty {
        Label("\(bundle.cards.count) cards ready", systemImage: "checkmark.circle")
      }

      if model.settingsStore.settings.avoidBreaksDuringMediaUse, model.mediaActivity.isActive {
        Label(model.mediaActivity.statusText, systemImage: "video.badge.checkmark")
      }

      Divider()

      Button("Start Break Now") {
        model.startBreakNow()
      }
      .keyboardShortcut("b")
      .accessibilityIdentifier("blink.menu.startBreak")
      .disabled(!model.isReadyForCardBreaks)

      Button(isPaused ? "Resume" : "Pause") {
        model.pauseOrResume()
      }
      .keyboardShortcut("p")
      .accessibilityIdentifier("blink.menu.pauseResume")

      Button("Refresh Decks") {
        Task { await model.refreshDecks() }
      }
      .accessibilityIdentifier("blink.menu.refreshDecks")

      Button("Open Anki") {
        model.openAnki()
      }
      .accessibilityIdentifier("blink.menu.openAnki")

      if model.isAnkiRunning, !model.isAnkiConnectAvailable {
        Button("Install AnkiConnect") {
          model.installAnkiConnect()
        }
        .accessibilityIdentifier("blink.menu.installAnkiConnect")
      }

      Divider()

      Button("Settings") {
        model.openSettings()
      }
      .keyboardShortcut(",", modifiers: .command)
      .accessibilityIdentifier("blink.menu.settings")

      Button("Quit Blink") {
        model.quit()
      }
      .keyboardShortcut("q")
      .accessibilityIdentifier("blink.menu.quit")
    }
    .padding(8)
    .frame(minWidth: 220, alignment: .leading)
  }

  private var isPaused: Bool {
    if case .paused = model.scheduler.state {
      return true
    }
    return false
  }
}
