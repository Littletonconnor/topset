import SwiftUI
import UIKit
import WebKit

/// The check's page in a web view, here because only `Store` reaches the network. It listens only to the page it opened.
@MainActor
public struct PersonCheckPage: UIViewRepresentable {
    private static let handler = "personCheck"

    private let url: URL
    private let onReport: (PersonCheckReport) -> Void

    public init(url: URL, onReport: @escaping (PersonCheckReport) -> Void) {
        self.url = url
        self.onReport = onReport
    }

    public func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(context.coordinator, name: Self.handler)
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.navigationDelegate = context.coordinator
        view.load(URLRequest(url: url, timeoutInterval: 15))
        return view
    }

    public func updateUIView(_ view: WKWebView, context: Context) {}

    public func makeCoordinator() -> Coordinator {
        Coordinator(host: url.host(), onReport: onReport)
    }

    public static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.stopLoading()
        // The web view holds its listener until told not to.
        view.configuration.userContentController.removeScriptMessageHandler(forName: handler)
    }

    public final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private let host: String?
        private let onReport: (PersonCheckReport) -> Void

        init(host: String?, onReport: @escaping (PersonCheckReport) -> Void) {
            self.host = host
            self.onReport = onReport
        }

        public func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == host,
                let body = message.body as? [String: Any], let report = PersonCheckReport(body)
            else { return }
            onReport(report)
        }

        public func webView(
            _ view: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: any Error
        ) {
            onReport(.failed(.offline))
        }
    }
}

/// What the check's page reports.
public enum PersonCheckReport: Equatable, Sendable {
    /// It needs a tap, so its page has to be seen.
    case asking
    case passed(String)
    case failed(SignInError)
}

extension PersonCheckReport {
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
