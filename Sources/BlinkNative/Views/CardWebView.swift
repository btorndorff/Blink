import SwiftUI
import WebKit

struct CardWebView: NSViewRepresentable {
  let html: String

  func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  func makeNSView(context: Context) -> WKWebView {
    let configuration = WKWebViewConfiguration()
    configuration.defaultWebpagePreferences.allowsContentJavaScript = true
    let webView = WKWebView(frame: .zero, configuration: configuration)
    webView.setValue(false, forKey: "drawsBackground")
    webView.setAccessibilityIdentifier("blink.web.card")
    return webView
  }

  func updateNSView(_ webView: WKWebView, context: Context) {
    guard context.coordinator.lastHTML != html else { return }
    context.coordinator.lastHTML = html
    webView.loadHTMLString(html, baseURL: nil)
  }

  final class Coordinator {
    var lastHTML: String?
  }
}
