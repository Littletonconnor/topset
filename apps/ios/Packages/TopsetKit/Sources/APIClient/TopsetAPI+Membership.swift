import Contracts
import Foundation

/// The free week and paying.
extension TopsetAPI {
    /// What is turned on for the lifter, payment among it. An open app hears it in `latest`; sign-in asks alone.
    public func features() async throws -> FeatureListRecord {
        try await fetch(.listFeatures, as: FeatureListRecord.self)
    }

    /// What is on for everyone, asked with no account.
    public func featuresForEveryone() async throws -> FeatureListRecord {
        try await fetch(.listFeaturesForEveryone, as: FeatureListRecord.self)
    }

    /// Where the lifter stands, by what Apple has told the server.
    public func membership() async throws -> MembershipRecord {
        try await fetch(.getMembership, as: MembershipRecord.self)
    }

    /// Hands over the subscription Apple signed on this phone. Idempotent.
    public func putMembership(_ proof: MembershipProofRecord) async throws -> MembershipRecord {
        try WireFormat.decoder().decode(MembershipRecord.self, from: try await send(.putMembership, body: proof))
    }
}
