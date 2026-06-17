import AppKit
import SwiftUI

private final class BreakPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { true }
}

@MainActor
final class BreakWindowController {
  private var windows: [NSWindow] = []
  private var keyMonitor: Any?

  func show(model: AppModel) {
    close()

    for (index, screen) in NSScreen.screens.enumerated() {
      let isPrimary = index == 0
      let panel = BreakPanel(
        contentRect: screen.frame,
        styleMask: [.borderless],
        backing: .buffered,
        defer: false,
        screen: screen
      )

      panel.title = "Blink Break"
      panel.level = .screenSaver
      panel.backgroundColor = .clear
      panel.isOpaque = false
      panel.hasShadow = false
      panel.hidesOnDeactivate = false
      panel.collectionBehavior = [
        .canJoinAllSpaces,
        .fullScreenAuxiliary,
        .stationary,
        .ignoresCycle,
      ]
      panel.ignoresMouseEvents = !isPrimary
      panel.contentView = NSHostingView(
        rootView: BreakPanelView(isPrimary: isPrimary)
          .environmentObject(model)
      )
      panel.setFrame(screen.frame, display: true)
      panel.orderFrontRegardless()

      if isPrimary {
        panel.makeKeyAndOrderFront(nil)
      }

      windows.append(panel)
    }

    keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
      if event.keyCode == 49 {
        model.handleKey(" ")
        return nil
      }
      if let characters = event.charactersIgnoringModifiers,
        ["1", "2", "3", "4"].contains(characters)
      {
        model.handleKey(characters)
        return nil
      }
      return event
    }

    NSApp.activate(ignoringOtherApps: true)
  }

  func close() {
    if let keyMonitor {
      NSEvent.removeMonitor(keyMonitor)
      self.keyMonitor = nil
    }
    for window in windows {
      window.close()
    }
    windows.removeAll()
  }
}
