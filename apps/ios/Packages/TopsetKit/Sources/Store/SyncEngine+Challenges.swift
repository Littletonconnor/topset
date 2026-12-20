import APIClient
import Contracts
import Foundation
import SwiftData

/// Challenges: invites, running challenges, past results and the trophy case
/// come down with the Friends tab. A decline, pause or leave still waiting to
/// go up keeps that challenge off the phone's copy.
extension SyncEngine {
    func pullChallenges(into state: FriendsState, using api: TopsetAPI) async throws {
        var challenges = try await api.challenges()
        let kinds: [OutboxEntry.Kind] = [.declineChallenge, .pauseChallenge, .leaveChallenge]
        let rawKinds = kinds.map(\.rawValue)
        let entries = (try? modelContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
        let waiting = Set(entries.filter { rawKinds.contains($0.kindRaw) }.map(\.recordID))
        challenges.invites.removeAll { waiting.contains($0.id) }
        challenges.running.removeAll { waiting.contains($0.id) }
        state.apply(challenges)
    }

    /// Invites friends, then reads challenges so the invite shows at once.
    func startChallenge(_ spec: ChallengeSpecRecord, using api: TopsetAPI) async throws -> ChallengeRecord {
        let started = try await api.startChallenge(spec)
        try await pullChallenges(into: friendsState(), using: api)
        save()
        return started
    }

    /// Joins, then reads challenges so it moves from the invites to running.
    func acceptChallenge(_ id: String, using api: TopsetAPI) async throws -> ChallengeRecord {
        let joined = try await api.acceptChallenge(id)
        try await pullChallenges(into: friendsState(), using: api)
        save()
        return joined
    }
}
