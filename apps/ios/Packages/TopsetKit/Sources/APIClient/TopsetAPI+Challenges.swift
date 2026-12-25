import Contracts
import Foundation

/// The challenge routes. Only the lifter's own session reaches them; no AI does.
extension TopsetAPI {
    /// Invites, running challenges, past results and the lifter's trophies.
    public func challenges() async throws -> ChallengesRecord {
        try await fetch(.getChallenges, as: ChallengesRecord.self)
    }

    /// Invites friends. Throws `APIError.rejected(status: 409, …)` when one of
    /// this kind already runs between you, or the lift can't be dueled on.
    public func startChallenge(_ spec: ChallengeSpecRecord) async throws -> ChallengeRecord {
        let data = try await send(.startChallenge(challengeId: spec.id), body: spec)
        return try WireFormat.decoder().decode(ChallengeRecord.self, from: data)
    }

    /// Joins. Throws `APIError.rejected(status: 409, …)` once the invite ran out.
    public func acceptChallenge(_ id: String) async throws -> ChallengeRecord {
        try WireFormat.decoder().decode(ChallengeRecord.self, from: try await send(.acceptChallenge(challengeId: id)))
    }

    /// Throws a ball, calls a set, matches one or takes the letter. Throws `APIError.rejected(status: 409, …)`
    /// when it isn't the lifter's turn, or the round has moved on.
    public func playChallenge(_ id: String, _ play: ChallengePlayRecord) async throws -> ChallengeRecord {
        let data = try await send(.playChallenge(challengeId: id), body: play)
        return try WireFormat.decoder().decode(ChallengeRecord.self, from: data)
    }

    /// Says no, silently. A challenge that is gone counts as done.
    public func declineChallenge(_ id: String) async throws {
        try await send(.declineChallenge(challengeId: id), alsoAccepting: [404])
    }

    /// Ends the challenge with no result. One already ended counts as done.
    public func pauseChallenge(_ id: String) async throws {
        try await send(.pauseChallenge(challengeId: id), alsoAccepting: [404, 409])
    }

    /// Leaves a league or a goal. One that is gone counts as done.
    public func leaveChallenge(_ id: String) async throws {
        try await send(.leaveChallenge(challengeId: id), alsoAccepting: [404, 409])
    }
}
