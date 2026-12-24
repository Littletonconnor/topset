import Contracts
import Foundation
import SwiftData
import os

/// The challenge writes that can't be refused: decline, pause and leave. Each
/// takes the challenge off the phone's copy and is queued in the outbox in the
/// same save. Also which results the lifter has seen, so each shows once.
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

    /// Results shown once at the top of the tab are not shown again.
    public func markSeen(_ ids: Set<String>) {
        guard !ids.isEmpty, let state = FriendsBook(context: context).state() else { return }
        state.markSeen(ids)
        commit("challenges.seen")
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
