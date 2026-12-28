import Foundation
@_exported import UIKit

public enum MessageComposeResult: Int, Sendable { case cancelled, sent, failed }

@MainActor public protocol MFMessageComposeViewControllerDelegate: NSObjectProtocol {
    func messageComposeViewController(
        _ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult)
}

@MainActor public class MFMessageComposeViewController: UINavigationController {
    public class func canSendText() -> Bool { true }
    public class func canSendAttachments() -> Bool { true }
    public weak var messageComposeDelegate: (any MFMessageComposeViewControllerDelegate)?
    @discardableResult
    public func addAttachmentData(_ data: Data, typeIdentifier uti: String, filename: String) -> Bool { true }
}
