import APIClient
import Contracts
import Foundation
import SwiftData

/// Challenges: invites, running challenges, past results and the trophy case
/// come down with the Friends tab. A decline, pause or leave still waiting to
/// go up keeps that challenge off the phone's copy, and a go still waiting stays counted in it.
extension SyncEngine {
    func pullChallenges(into state: FriendsState, using api: TopsetAPI) async throws {
        takeChallenges(try await api.challenges(), into: state)
    }

    func takeChallenges(_ latest: ChallengesRecord, into state: FriendsState) {
        var challenges = latest
        let kinds: [OutboxEntry.Kind] = [.declineChallenge, .pauseChallenge, .leaveChallenge]
        let rawKinds = kinds.map(\.rawValue)
        let entries = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<OutboxEntry>()) } ?? []
        let waiting = Set(entries.filter { rawKinds.contains($0.kindRaw) }.map(\.recordID))
        challenges.invites.removeAll { waiting.contains($0.id) }
        challenges.running.removeAll { waiting.contains($0.id) }
        challenges.count(entries.filter { $0.kind == .playChallenge }.compactMap { ChallengeGo.read($0.recordID) })
        let old = state.challengesData == nil ? nil : state.challenges
        if let old { state.forgetTurned(from: old, to: challenges) }
        state.apply(challenges)
        announce(challenges, old: old, seen: state.seenResults)
    }

    /// A result that just came in gets one notification, under its switch.
    private func announce(_ challenges: ChallengesRecord, old: ChallengesRecord?, seen: Set<String>) {
        let today = LocalDate.string(for: .now)
        guard let news = ChallengeArrival.news(challenges, old: old, seen: seen, today: today) else { return }
        let notify =
            Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<Preferences>()) }?.first?
            .notifyChallengeResults
            ?? true
        AppNotifications.challengeEnded(AppNotifications.challengeResult(news), id: news.id, enabled: notify)
        Diagnostics.note("challenge result arrived", area: "friends", ["kind": .name(news.kind.rawValue)])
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

    /// Makes a play in a game, then reads challenges so everyone's turn shows at once.
    func playChallenge(_ id: String, _ play: ChallengePlayRecord, using api: TopsetAPI) async throws -> ChallengeRecord
    {
        let played = try await api.playChallenge(id, play)
        try await pullChallenges(into: friendsState(), using: api)
        save()
        return played
    }
}
