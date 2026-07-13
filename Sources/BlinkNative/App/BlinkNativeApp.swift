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
    .defaultSize(width: 520, height: 440)

    MenuBarExtra("Blink", systemImage: model.menuBarSystemImage) {
      MenuBarView()
        .environmentObject(model)
    }
  }
}
