import Contracts
import Foundation
import SwiftData

/// One message the lifter sent from Settings › Send feedback. Kept on the
/// phone so the outbox can resend it until the server has it; the lifter
/// never edits it after Send.
@Model
public final class FeedbackMessage {
    /// "fbk_" and a ULID, the id the server stores it under.
    @Attribute(.unique) public var id: String
    public var body: String
    /// "1.0 (42)".
    public var appVersion: String
    /// "iPhone17,1 · iOS 26.2".
    public var device: String
    /// The screen it was sent from, such as "settings".
    public var screen: String?
    public var sentAt: Date

    init(body: String, appVersion: String, device: String, screen: String?, at date: Date) {
        id = FeedbackID().rawValue
        self.body = body
        self.appVersion = appVersion
        self.device = device
        self.screen = screen
        sentAt = date
    }

    /// The message as PUT /v1/feedback/{id} takes it.
    var record: FeedbackRecord? {
        guard let id = FeedbackID(rawValue: id) else { return nil }
        return FeedbackRecord(
            id: id, body: body, appVersion: appVersion, device: device, screen: screen, sentAt: sentAt)
    }
}
