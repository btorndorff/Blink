import SwiftUI

@main
struct BlinkNativeApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
  @StateObject private var model = AppModel()

  var body: some Scene {
    WindowGroup("Blink", id: "main") {
      DashboardView()
        .environmentObject(model)
    }
    .defaultSize(width: 420, height: 280)

    MenuBarExtra("Blink", systemImage: model.menuBarSystemImage) {
      MenuBarView()
        .environmentObject(model)
    }
  }
}
