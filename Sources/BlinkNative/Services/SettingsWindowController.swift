import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
  private var window: NSWindow?

  func show(model: AppModel) {
    if let window {
      window.makeKeyAndOrderFront(nil)
      NSApp.activate(ignoringOtherApps: true)
      return
    }

    let hostingView = NSHostingView(
      rootView: SettingsView()
        .environmentObject(model)
    )

    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 560, height: 430),
      styleMask: [.titled, .closable, .miniaturizable],
      backing: .buffered,
      defer: false
    )
    window.title = "Blink Settings"
    window.contentView = hostingView
    window.delegate = self
    window.center()
    window.isReleasedWhenClosed = false
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    self.window = window
  }

  func windowWillClose(_ notification: Notification) {
    window = nil
  }
}
