import APIClient
import Contracts
import Foundation

/// The free week and paying.
extension SyncService {
    /// Sends the subscription Apple signed on this phone, or only reads where
    /// the lifter stands. Nil when the server couldn't say.
    func membership(sending proof: MembershipProofRecord?) async -> MembershipRecord? {
        let outcome = await friendsRequest(area: "membership.read") { api in
            if let proof { return try await api.putMembership(proof) }
            return try await api.membership()
        }
        guard case .done(let membership) = outcome else { return nil }
        return membership
    }

    /// The signed-in account's own id, which Apple keeps with a subscription.
    func accountUUID() async -> UUID? {
        await configuration?.account.userID.flatMap(UUID.init(uuidString:))
    }
}
