import Foundation

/// GET /v1/proposals: `{ "proposals": [...] }`. A draft this build can't
/// read (a newer kind of payload, say) is left out and counted, so one odd
/// draft never hides every other draft from the phone.
public struct ProposalList: Codable, Sendable {
    public var proposals: [ProposalRecord]
    /// Drafts in the answer that didn't decode.
    public var unreadable: Int

    public init(proposals: [ProposalRecord], unreadable: Int = 0) {
        self.proposals = proposals
        self.unreadable = unreadable
    }

    enum CodingKeys: String, CodingKey {
        case proposals
    }

    /// Decodes to nothing; reading one moves past an element that failed.
    private struct Skipped: Decodable {}

    public init(from decoder: any Decoder) throws {
        var items = try decoder.container(keyedBy: CodingKeys.self).nestedUnkeyedContainer(forKey: .proposals)
        var proposals: [ProposalRecord] = []
        var unreadable = 0
        while !items.isAtEnd {
            if let record = try? items.decode(ProposalRecord.self) {
                proposals.append(record)
            } else {
                // A failed decode leaves the cursor where it was.
                _ = try items.decode(Skipped.self)
                unreadable += 1
            }
        }
        self.init(proposals: proposals, unreadable: unreadable)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(proposals, forKey: .proposals)
    }
}
