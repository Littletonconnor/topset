import Contracts
import Foundation

/// The Ran with routes. Only the lifter's own session reaches them; no AI does.
extension TopsetAPI {
    /// Asks waiting on the lifter, and who they ran with.
    public func runsTogether() async throws -> RunsTogetherRecord {
        try await fetch(.getRunsTogether, as: RunsTogetherRecord.self)
    }

    /// Friends whose own run started within 30 minutes of this one.
    public func runNearby(_ sessionID: String) async throws -> [String] {
        try await fetch(.getRunNearby(sessionId: sessionID), as: RunNearbyRecord.self).friendIDs
    }

    /// Asks friends whether they ran this run with the lifter.
    public func askRanWith(_ sessionID: String, friendIDs: [String]) async throws -> RunsTogetherRecord {
        let data = try await send(.askRanWith(sessionId: sessionID), body: RanWithSpecRecord(friendIDs: friendIDs))
        return try WireFormat.decoder().decode(RunsTogetherRecord.self, from: data)
    }

    /// Says yes or no to a friend's ask.
    public func answerRanWith(_ id: String, yes: Bool) async throws -> RunsTogetherRecord {
        let data = try await send(.answerRanWith(askId: id), body: RanWithAnswerRecord(yes: yes))
        return try WireFormat.decoder().decode(RunsTogetherRecord.self, from: data)
    }

    /// Removes a link from both runs. One that is gone counts as done.
    public func removeRanWith(_ id: String) async throws {
        try await send(.removeRanWith(askId: id), alsoAccepting: [404])
    }
}
