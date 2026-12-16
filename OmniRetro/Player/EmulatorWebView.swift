//
//  EmulatorWebView.swift
//  OmniRetro
//

import SwiftUI
import WebKit

/// Receives lifecycle and error messages from the emulator page.
@Observable
final class EmulatorBridge {
    var isReady = false
    var isStarted = false
    var lastError: String?
    var didExit = false

    func handle(_ message: [String: Any]) {
        switch message["type"] as? String {
        case "ready": isReady = true
        case "started": isStarted = true
        case "exit": didExit = true
        case "error": lastError = message["message"] as? String ?? "Unknown error"
        case "stateSaved": break
        default: break
        }
    }
}

struct EmulatorWebView: UIViewRepresentable {
    let url: URL
    let bridge: EmulatorBridge
    let relay: GameInputRelay

    func makeCoordinator() -> Coordinator {
        let coordinator = Coordinator(bridge: bridge)
        relay.attach(
            send: { key, down in coordinator.press(key: key, down: down) },
            run: { js in coordinator.evaluate(js) }
        )
        return coordinator
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.preferences.isElementFullscreenEnabled = true

        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "omni")
        configuration.userContentController = controller

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.allowsBackForwardNavigationGestures = false
        if #available(iOS 16.4, *) {
            webView.isInspectable = true
        }
        webView.load(URLRequest(url: url))
        context.coordinator.webView = webView
        context.coordinator.hasLoaded = true
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.stopLoading()
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "omni")
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let bridge: EmulatorBridge
        weak var webView: WKWebView?
        var hasLoaded = false

        init(bridge: EmulatorBridge) {
            self.bridge = bridge
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard let body = message.body as? [String: Any] else { return }
            Task { @MainActor in bridge.handle(body) }
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation!,
            withError error: Error
        ) {
            Task { @MainActor in bridge.lastError = error.localizedDescription }
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: Error
        ) {
            Task { @MainActor in bridge.lastError = error.localizedDescription }
        }

        /// Feeds a button press to the page's keyboard bridge.
        func press(key: String, down: Bool) {
            let js = "window.omniInput && window.omniInput('\(key)', \(down));"
            Task { @MainActor in webView?.evaluateJavaScript(js) }
        }

        func evaluate(_ js: String) {
            Task { @MainActor in webView?.evaluateJavaScript(js) }
        }
    }
}