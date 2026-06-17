import SwiftUI

struct EyeRestBreakView: View {
  @EnvironmentObject private var model: AppModel
  let message: String?

  var body: some View {
    VStack(spacing: 22) {
      Image(systemName: "eyes")
        .font(.system(size: 58, weight: .light))
        .foregroundStyle(.white)

      VStack(spacing: 8) {
        Text("Look away for a moment")
          .font(.system(size: 34, weight: .semibold))
        Text(message ?? "Rest your eyes and shoulders before getting back to work.")
          .font(.title3)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }
      .foregroundStyle(.white)

      VStack(spacing: 8) {
        ProgressView(value: model.breakProgress)
          .frame(maxWidth: 480)
        Text(model.remainingBreakText)
          .font(.system(.body, design: .monospaced))
          .foregroundStyle(.white.opacity(0.8))
      }

      HStack(spacing: 12) {
        Button {
          Task { await model.snoozeActiveBreak() }
        } label: {
          Label("Snooze", systemImage: "clock")
        }
        .accessibilityIdentifier("blink.break.eyeRest.snooze")

        Button(role: .destructive) {
          Task { await model.endBreak() }
        } label: {
          Label("End Break", systemImage: "xmark")
        }
        .accessibilityIdentifier("blink.break.eyeRest.end")
      }
      .controlSize(.large)
    }
    .padding(40)
    .frame(maxWidth: 720)
    .accessibilityIdentifier("blink.break.eyeRest")
  }
}
