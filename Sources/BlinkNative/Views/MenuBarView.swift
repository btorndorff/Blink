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

      Divider()

      Button("Start Break Now") {
        model.startBreakNow()
      }
      .keyboardShortcut("b")

      Button(isPaused ? "Resume" : "Pause") {
        model.pauseOrResume()
      }
      .keyboardShortcut("p")

      Button("Refresh Decks") {
        Task { await model.refreshDecks() }
      }

      Button("Open Anki") {
        model.openAnki()
      }

      Divider()

      Button("Settings") {
        model.openSettings()
      }
      .keyboardShortcut(",", modifiers: .command)

      Button("Quit Blink") {
        model.quit()
      }
      .keyboardShortcut("q")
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
