import Contracts
import Foundation
import SwiftData
import os

/// The challenge writes that can't be refused: decline, pause and leave, which
/// take the challenge off the phone's copy, and a go at one counted on trust, which
/// counts there at once. Each is queued in the outbox in the same save. Also which results the lifter has seen, so each shows once.
@MainActor
public struct ChallengesBook {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "challenges")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// Says no to an invite; the friend is not told.
    public func decline(_ id: String, at date: Date = .now) {
        drop(id)
        Outbox.enqueue(.declineChallenge, recordID: id, in: context, at: date)
        commit("challenges.decline")
    }

    /// Ends the challenge for everyone with no result.
    public func pause(_ id: String, at date: Date = .now) {
        drop(id)
        Outbox.enqueue(.pauseChallenge, recordID: id, in: context, at: date)
        commit("challenges.pause")
    }

    /// Leaves a league, a goal or a challenge with several friends.
    public func leave(_ id: String, at date: Date = .now) {
        drop(id)
        Outbox.enqueue(.leaveChallenge, recordID: id, in: context, at: date)
        commit("challenges.leave")
    }

    /// Counts push-ups just done, or a hang or a deck just timed, and hands back what to undo.
    @discardableResult
    public func count(_ go: ChallengeGo, in id: String) -> CountedGo {
        let go = apart(go, in: id)
        let before = FriendsBook(context: context).state()?.challenges.running.first { $0.id == id }?
            .members.first(where: \.me)?.score
        update(id) { $0.count(go) }
        Outbox.enqueue(.playChallenge, recordID: go.key(for: id), in: context)
        commit("challenges.go")
        return CountedGo(challengeID: id, go: go, before: before)
    }

    /// The go at a second no waiting go has: the server tells goes apart by when they were done.
    private func apart(_ go: ChallengeGo, in id: String) -> ChallengeGo {
        let waiting = Diagnostics.attempt { try context.fetch(FetchDescriptor<OutboxEntry>()) } ?? []
        let taken = Set(
            waiting.filter { $0.kind == .playChallenge }.compactMap { ChallengeGo.read($0.recordID) }
                .filter { $0.challengeID == id }.map(\.go.at))
        var go = go
        while taken.contains(go.at) { go.at += 1 }
        return go
    }

    /// Takes a go back, here and on the server.
    public func undo(_ counted: CountedGo) {
        update(counted.challengeID) { $0.setMyScore(counted.before) }
        Outbox.enqueue(.playChallenge, recordID: counted.go.undone.key(for: counted.challengeID), in: context)
        commit("challenges.undo")
    }

    /// A go the lifter can still take back.
    public struct CountedGo: Equatable, Sendable {
        let challengeID: String
        let go: ChallengeGo
        /// Their score before it.
        let before: Double?
    }

    /// Results shown once at the top of the tab are not shown again.
    public func markSeen(_ ids: Set<String>) {
        guard !ids.isEmpty, let state = FriendsBook(context: context).state() else { return }
        state.markSeen(ids)
        commit("challenges.seen")
    }

    private func update(_ id: String, _ change: (inout ChallengeRecord) -> Void) {
        guard let state = FriendsBook(context: context).state() else { return }
        var challenges = state.challenges
        guard let place = challenges.running.firstIndex(where: { $0.id == id }) else { return }
        change(&challenges.running[place])
        state.apply(challenges)
    }

    private func drop(_ id: String) {
        guard let state = FriendsBook(context: context).state() else { return }
        var challenges = state.challenges
        challenges.invites.removeAll { $0.id == id }
        challenges.running.removeAll { $0.id == id }
        state.apply(challenges)
    }

    private func commit(_ area: String) {
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save challenges: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: area)
        }
    }
}
