import Foundation

/// Something the server turns on for chosen people, with no update. Off until the server says so.
/// `FeatureName` in packages/schema/src/features.ts.
public enum Feature: String, CaseIterable, Sendable {
    case paywall
    /// Emailed sign-in codes have 8 digits, not 6.
    case longCodes = "long_codes"
    /// Someone who signs in by email can add a passkey, and use it in place of a code.
    case passkeys
    /// You shows how many lifters there are, and lists them by name to add.
    case findPeople = "find_people"
}

/// GET /v1/features: what is on for this lifter, and the oldest build that still works well with the server.
public struct FeatureListRecord: Codable, Hashable, Sendable {
    /// Plain names, so one newer than this build is skipped.
    public var features: [String]
    /// "682" of "682.1"; nil from a server that doesn't say.
    public var oldestBuild: Int?

    enum CodingKeys: String, CodingKey {
        case features
        case oldestBuild = "oldest_build"
    }

    public init(features: [String], oldestBuild: Int? = nil) {
        self.features = features
        self.oldestBuild = oldestBuild
    }
}
