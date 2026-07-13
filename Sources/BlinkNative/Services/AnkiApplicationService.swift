import AppKit
import Foundation

@MainActor
final class AnkiApplicationService {
  static let addOnCode = "2055492159"

  private let bundleIdentifiers = [
    "net.ankiweb.launcher",
    "net.ankiweb.dtop",
  ]

  var applicationURL: URL? {
    for bundleIdentifier in bundleIdentifiers {
      if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
        return url
      }
    }

    let candidateURLs = [
      URL(fileURLWithPath: "/Applications/Anki.app"),
      FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Applications/Anki.app"),
    ]
    return candidateURLs.first { FileManager.default.fileExists(atPath: $0.path) }
  }

  var runningApplication: NSRunningApplication? {
    for bundleIdentifier in bundleIdentifiers {
      if let application = NSRunningApplication.runningApplications(
        withBundleIdentifier: bundleIdentifier
      ).first {
        return application
      }
    }
    return nil
  }

  var isInstalled: Bool {
    applicationURL != nil
  }

  var isRunning: Bool {
    runningApplication != nil
  }

  @discardableResult
  func openAnki() -> Bool {
    if let runningApplication {
      return runningApplication.activate(options: [.activateAllWindows])
    }
    guard let applicationURL else { return false }
    return NSWorkspace.shared.open(applicationURL)
  }

  func openAnkiDownload() {
    NSWorkspace.shared.open(URL(string: "https://apps.ankiweb.net")!)
  }

  func openAnkiConnectPage() {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(Self.addOnCode, forType: .string)
    NSWorkspace.shared.open(URL(string: "https://ankiweb.net/shared/info/2055492159")!)
  }
}
