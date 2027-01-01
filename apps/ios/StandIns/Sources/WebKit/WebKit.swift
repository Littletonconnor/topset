@_exported import FoundationNetworking
@_exported import UIKit

@MainActor public final class WKWebViewConfiguration: NSObject {
    public var userContentController = WKUserContentController()
    public nonisolated override init() { super.init() }
}
@MainActor public final class WKUserContentController: NSObject {
    public nonisolated override init() { super.init() }
    public func add(_ handler: any WKScriptMessageHandler, name: String) {}
    public func removeScriptMessageHandler(forName name: String) {}
}
@MainActor public protocol WKScriptMessageHandler: NSObjectProtocol {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage)
}
@MainActor public final class WKScriptMessage: NSObject {
    public let body: Any = ""
    public let name = ""
    public let frameInfo = WKFrameInfo()
    nonisolated override init() { super.init() }
}
@MainActor public final class WKFrameInfo: NSObject {
    public let isMainFrame = true
    public let securityOrigin = WKSecurityOrigin()
    nonisolated override init() { super.init() }
}
@MainActor public final class WKSecurityOrigin: NSObject {
    public let `protocol` = ""
    public let host = ""
    public let port = 0
    nonisolated override init() { super.init() }
}
@MainActor public final class WKNavigation: NSObject {}
@MainActor public protocol WKNavigationDelegate: NSObjectProtocol {
    func webView(_ view: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: any Error)
    func webView(_ view: WKWebView, didFail navigation: WKNavigation?, withError error: any Error)
}
extension WKNavigationDelegate {
    public func webView(
        _ view: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: any Error
    ) {}
    public func webView(_ view: WKWebView, didFail navigation: WKNavigation?, withError error: any Error) {}
}
@MainActor public final class WKWebView: UIView {
    public let configuration: WKWebViewConfiguration
    public weak var navigationDelegate: (any WKNavigationDelegate)?
    public var isOpaque = true
    public init(frame: CGRect, configuration: WKWebViewConfiguration) {
        self.configuration = configuration
        super.init(frame: frame)
    }
    @discardableResult public func load(_ request: URLRequest) -> WKNavigation? { nil }
    public func stopLoading() {}
}
