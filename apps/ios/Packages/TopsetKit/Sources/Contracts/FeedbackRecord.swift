import Foundation

/// One message from Settings › Send feedback, as PUT /v1/feedback/{id} takes
/// it: `FeedbackSpec` in packages/schema/src/feedback.ts. Only Topset's
/// developer reads it, through their AI.
public struct FeedbackRecord: Codable, Hashable, Sendable, Identifiable {
    /// The most a lifter types in one message (`FEEDBACK_MAX_CHARS`).
    public static let maxCharacters = 2000

    public var id: FeedbackID
    public var body: String
    /// "1.0 (42)".
    public var appVersion: String
    /// "iPhone17,1 · iOS 26.2".
    public var device: String
    /// The screen it was sent from, such as "settings".
    public var screen: String?
    /// When the lifter tapped Send.
    public var sentAt: Date

    public init(id: FeedbackID, body: String, appVersion: String, device: String, screen: String?, sentAt: Date) {
        self.id = id
        self.body = body
        self.appVersion = appVersion
        self.device = device
        self.screen = screen
        self.sentAt = sentAt
    }

    enum CodingKeys: String, CodingKey {
        case id
        case body
        case appVersion = "app_version"
        case device
        case screen
        case sentAt = "sent_at"
    }

    /// Keys are never dropped: a message with no screen sends `"screen": null`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(body, forKey: .body)
        try container.encode(appVersion, forKey: .appVersion)
        try container.encode(device, forKey: .device)
        try container.encode(screen, forKey: .screen)
        try container.encode(sentAt, forKey: .sentAt)
    }
}
