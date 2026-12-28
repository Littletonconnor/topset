import Contracts
import Foundation

extension TopsetAPI {
    /// The challenges that start themselves: which are on, and where everyone stands.
    public func automaticChallenges() async throws -> AutomaticChallengesRecord {
        try await fetch(.getAutomaticChallenges, as: AutomaticChallengesRecord.self)
    }

    public func setAutomatic(_ kind: AutomaticChallengesRecord.Kind, on: Bool) async throws {
        try await send(.putAutomaticChallenge(kind: kind.rawValue), body: AutomaticSwitch(on: on))
    }
}

private struct AutomaticSwitch: Encodable {
    let on: Bool
}
