import SwiftUI

struct AnkiSetupView: View {
  @EnvironmentObject private var model: AppModel

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        VStack(alignment: .leading, spacing: 3) {
          Text("Connect Anki")
            .font(.headline)
          Text("Complete these steps before Blink schedules card breaks.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }

        Spacer()

        if model.isCheckingSetup {
          ProgressView()
            .controlSize(.small)
        } else {
          Button {
            Task { await model.refreshDecks() }
          } label: {
            Image(systemName: "arrow.clockwise")
          }
          .buttonStyle(.borderless)
          .help("Check setup again")
          .accessibilityIdentifier("blink.setup.refresh")
        }
      }

      setupRow(
        title: "Anki",
        detail: ankiDetail,
        isReady: model.isAnkiRunning,
        actionTitle: ankiActionTitle,
        actionSystemImage: model.isAnkiInstalled ? "play.fill" : "arrow.down.circle",
        action: model.openAnki
      )

      Divider().padding(.leading, 36)

      setupRow(
        title: "AnkiConnect",
        detail: ankiConnectDetail,
        isReady: model.isAnkiConnectAvailable,
        actionTitle: ankiConnectActionTitle,
        actionSystemImage: "puzzlepiece.extension",
        action: model.installAnkiConnect
      )

      if let message = model.setupActionMessage {
        Label(message, systemImage: "checkmark.circle")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
  }

  private var ankiDetail: String {
    if model.isAnkiRunning {
      return "Open"
    }
    if model.isAnkiInstalled {
      return "Installed, but not open"
    }
    return "Not installed"
  }

  private var ankiActionTitle: String? {
    if model.isAnkiRunning {
      return nil
    }
    return model.isAnkiInstalled ? "Open" : "Get Anki"
  }

  private var ankiConnectDetail: String {
    if let version = model.ankiConnectVersion, model.isAnkiConnectAvailable {
      return "Connected, API v\(version)"
    }
    if !model.isAnkiRunning {
      return "Checked after Anki opens"
    }
    return "Not responding"
  }

  private var ankiConnectActionTitle: String? {
    guard model.isAnkiRunning, !model.isAnkiConnectAvailable else { return nil }
    return "Install"
  }

  private func setupRow(
    title: String,
    detail: String,
    isReady: Bool,
    actionTitle: String?,
    actionSystemImage: String,
    action: @escaping () -> Void
  ) -> some View {
    HStack(spacing: 12) {
      Image(systemName: isReady ? "checkmark.circle.fill" : "circle")
        .font(.system(size: 17, weight: .semibold))
        .foregroundStyle(isReady ? Color.green : Color.secondary)
        .frame(width: 24)

      VStack(alignment: .leading, spacing: 2) {
        Text(title)
          .fontWeight(.medium)
        Text(detail)
          .font(.caption)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }

      Spacer()

      if let actionTitle {
        Button {
          action()
        } label: {
          Label(actionTitle, systemImage: actionSystemImage)
        }
        .accessibilityIdentifier("blink.setup.\(title.lowercased()).action")
      }
    }
  }
}
