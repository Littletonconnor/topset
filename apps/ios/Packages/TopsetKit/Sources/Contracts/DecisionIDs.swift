/// The ids the phone already gave what deciding a draft writes, sent with the
/// accept or reject so the phone's change log and the server's name the same
/// change: `ProposalAcceptance` in packages/schema/src/audit.ts.
public struct DecisionIDs: Hashable, Sendable {
    /// The change-log entry for the decision.
    public var changeID: ChangeID?
    /// The version an accepted change becomes, or a new program's version 1.
    public var versionID: VersionID?
    /// The override an accepted session adjustment becomes.
    public var overrideID: SessionOverrideID?

    public init(changeID: ChangeID? = nil, versionID: VersionID? = nil, overrideID: SessionOverrideID? = nil) {
        self.changeID = changeID
        self.versionID = versionID
        self.overrideID = overrideID
    }
}

/// Ids left out are left out of the body, and the server makes them.
extension DecisionIDs: Encodable {
    enum CodingKeys: String, CodingKey {
        case changeID = "change_id"
        case versionID = "version_id"
        case overrideID = "override_id"
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(changeID, forKey: .changeID)
        try container.encodeIfPresent(versionID, forKey: .versionID)
        try container.encodeIfPresent(overrideID, forKey: .overrideID)
    }
}
