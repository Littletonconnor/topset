import DesignSystem
import Store
import SwiftUI
import WebKit

/// The check that a person is asking for a code, run by a page of Topset's in a web view. It takes no room
/// until the check wants a tap.
struct PersonCheck: View {
    let sender: CodeSender

    var body: some View {
        if let page = sender.page {
            CheckPage(url: page) { sender.take($0) }
                // Nearly transparent rather than hidden, so the page keeps running.
                .frame(height: sender.isAsking ? 72 : 1)
                .opacity(sender.isAsking ? 1 : 0.02)
                .accessibilityHidden(!sender.isAsking)
        }
    }
}

/// The web view. It listens only to the page it opened.
private struct CheckPage: UIViewRepresentable {
    private static let handler = "personCheck"

    let url: URL
    let onReport: (CodeSender.Report) -> Void

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(context.coordinator, name: Self.handler)
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.navigationDelegate = context.coordinator
        view.load(URLRequest(url: url, timeoutInterval: 15))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(host: url.host(), onReport: onReport)
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.stopLoading()
        // The web view holds its listener until told not to.
        view.configuration.userContentController.removeScriptMessageHandler(forName: handler)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private let host: String?
        private let onReport: (CodeSender.Report) -> Void

        init(host: String?, onReport: @escaping (CodeSender.Report) -> Void) {
            self.host = host
            self.onReport = onReport
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == host,
                let body = message.body as? [String: Any], let report = CodeSender.Report(body)
            else { return }
            onReport(report)
        }

        func webView(
            _ view: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: any Error
        ) {
            onReport(.failed(.offline))
        }
    }
}

extension CodeSender.Report {
    /// Reads the page's own message: `{ state: "passed", token: "…" }`.
    init?(_ message: [String: Any]) {
        switch message["state"] as? String {
        case "asking": self = .asking
        case "passed":
            guard let token = message["token"] as? String, !token.isEmpty else { return nil }
            self = .passed(token)
        case "failed": self = .failed(.needsCheck)
        default: return nil
        }
    }
}
