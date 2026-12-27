@_exported import Foundation
@_exported import FoundationGaps

public enum WCSessionActivationState: Int, Sendable { case notActivated, inactive, activated }
public final class WCSessionUserInfoTransfer: NSObject { public func cancel() {} }
public protocol WCSessionDelegate: NSObjectProtocol {
    func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?)
}
public final class WCSession: NSObject, @unchecked Sendable {
    public static let `default` = WCSession()
    public class func isSupported() -> Bool { false }
    public weak var delegate: (any WCSessionDelegate)?
    public var activationState: WCSessionActivationState { .notActivated }
    public var isReachable: Bool { false }
    public var receivedApplicationContext: [String: Any] { [:] }
    public var isPaired: Bool { false }
    public var isWatchAppInstalled: Bool { false }
    public var outstandingUserInfoTransfers: [WCSessionUserInfoTransfer] { [] }
    public func activate() {}
    public func updateApplicationContext(_ context: [String: Any]) throws {}
    @discardableResult public func transferUserInfo(_ info: [String: Any] = [:]) -> WCSessionUserInfoTransfer {
        WCSessionUserInfoTransfer()
    }
    public func sendMessageData(
        _ data: Data, replyHandler: (@Sendable (Data) -> Void)?, errorHandler: (@Sendable (any Error) -> Void)? = nil
    ) {}
}
