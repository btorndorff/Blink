import BlinkCore
import SwiftUI

struct BreakPanelView: View {
  @EnvironmentObject private var model: AppModel
  let isPrimary: Bool

  var body: some View {
    ZStack {
      Rectangle()
        .fill(.regularMaterial)
        .overlay(Color.black.opacity(0.35))
        .ignoresSafeArea()

      if isPrimary, let session = model.activeSession {
        AnkiReviewView(session: session)
      } else {
        EyeRestBreakView(message: model.activeBundle?.message)
      }
    }
    .focusable()
    .accessibilityIdentifier(isPrimary ? "blink.break.primaryPanel" : "blink.break.secondaryPanel")
  }
}
