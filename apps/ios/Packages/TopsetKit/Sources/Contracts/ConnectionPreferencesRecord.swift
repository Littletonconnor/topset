import Foundation

/// The switches the lifter sets on one AI connection, sent whole to
/// PUT /v1/connections/{id}/preferences: `ConnectionPreferences` in
/// packages/schema/src/audit.ts.
public struct ConnectionPreferencesRecord: Codable, Hashable, Sendable {
    /// Accept one-off changes to today's workout without asking.
    public var autoAcceptSessionTweaks: Bool
    /// Keep the AI's check-ins and reviews in Topset, not only in the chat.
    public var saveReports: Bool
    /// Let the AI read readiness, sleep and HRV.
    public var sharesHealth: Bool
    /// Let the AI post findings to the lifter's Home.
    public var postsToHome: Bool

    public init(autoAcceptSessionTweaks: Bool, saveReports: Bool, sharesHealth: Bool, postsToHome: Bool = true) {
        self.autoAcceptSessionTweaks = autoAcceptSessionTweaks
        self.saveReports = saveReports
        self.sharesHealth = sharesHealth
        self.postsToHome = postsToHome
    }

    enum CodingKeys: String, CodingKey {
        case autoAccept = "auto_accept"
        case saveReports = "save_reports"
        case sharesHealth = "shares_health"
        case postsToHome = "posts_to_home"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        autoAcceptSessionTweaks = try container.decode(String.self, forKey: .autoAccept) == "session_adjustments"
        saveReports = try container.decode(Bool.self, forKey: .saveReports)
        sharesHealth = try container.decode(Bool.self, forKey: .sharesHealth)
        postsToHome = try container.decodeIfPresent(Bool.self, forKey: .postsToHome) ?? true
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(autoAcceptSessionTweaks ? "session_adjustments" : "off", forKey: .autoAccept)
        try container.encode(saveReports, forKey: .saveReports)
        try container.encode(sharesHealth, forKey: .sharesHealth)
        try container.encode(postsToHome, forKey: .postsToHome)
    }
}
