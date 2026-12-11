import Foundation

/// One line of the phone's change log about a program, under the phone's own
/// id: `ProgramChangeRecord` in packages/schema/src/programSync.ts.
public struct ProgramChangeRecord: Hashable, Sendable, Identifiable {
    public enum Action: String, Codable, Hashable, Sendable {
        case programCreated = "program.created"
        case versionCreated = "version.created"
        case programEnded = "program.ended"
        case overrideAdded = "override.added"
        case changeReverted = "change.reverted"
    }

    public var id: ChangeID
    public var at: Date
    public var action: Action
    /// "Added lateral raises to Push A". At most 120 characters.
    public var summary: String
    public var beforeVersionID: VersionID?
    public var afterVersionID: VersionID?
    public var overrideID: SessionOverrideID?
    /// The change this one undid.
    public var revertOf: ChangeID?

    public init(
        id: ChangeID,
        at: Date,
        action: Action,
        summary: String,
        beforeVersionID: VersionID? = nil,
        afterVersionID: VersionID? = nil,
        overrideID: SessionOverrideID? = nil,
        revertOf: ChangeID? = nil
    ) {
        self.id = id
        self.at = at
        self.action = action
        self.summary = String(summary.prefix(120))
        self.beforeVersionID = beforeVersionID
        self.afterVersionID = afterVersionID
        self.overrideID = overrideID
        self.revertOf = revertOf
    }
}

extension ProgramChangeRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, at, action, summary
        case beforeVersionID = "before_version_id"
        case afterVersionID = "after_version_id"
        case overrideID = "override_id"
        case revertOf = "revert_of"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(ChangeID.self, forKey: .id)
        at = try container.decode(Date.self, forKey: .at)
        action = try container.decode(Action.self, forKey: .action)
        summary = try container.decode(String.self, forKey: .summary)
        beforeVersionID = try container.decodeIfPresent(VersionID.self, forKey: .beforeVersionID)
        afterVersionID = try container.decodeIfPresent(VersionID.self, forKey: .afterVersionID)
        overrideID = try container.decodeIfPresent(SessionOverrideID.self, forKey: .overrideID)
        revertOf = try container.decodeIfPresent(ChangeID.self, forKey: .revertOf)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(at, forKey: .at)
        try container.encode(action, forKey: .action)
        try container.encode(summary, forKey: .summary)
        try container.encode(beforeVersionID, forKey: .beforeVersionID)
        try container.encode(afterVersionID, forKey: .afterVersionID)
        try container.encode(overrideID, forKey: .overrideID)
        try container.encode(revertOf, forKey: .revertOf)
    }
}
