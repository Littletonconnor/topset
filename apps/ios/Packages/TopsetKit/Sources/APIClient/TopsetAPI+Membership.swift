import Contracts
import Foundation

/// The free week and paying.
extension TopsetAPI {
    /// Where the lifter stands, by what Apple has told the server.
    public func membership() async throws -> MembershipRecord {
        try await fetch(.getMembership, as: MembershipRecord.self)
    }

    /// Hands over the subscription Apple signed on this phone. Idempotent.
    public func putMembership(_ proof: MembershipProofRecord) async throws -> MembershipRecord {
        try WireFormat.decoder().decode(MembershipRecord.self, from: try await send(.putMembership, body: proof))
    }
}
