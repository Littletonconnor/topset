import APIClient
import Contracts
import Foundation
import SwiftData
import os

/// Sends the outbox to the API, oldest first, on its own database context so
/// the main thread never waits on a request or a fetch (RFC 0008, part 4).
public actor SyncEngine {
    let modelContainer: ModelContainer
    /// Made on first use, so off the main thread.
    lazy var modelContext = ModelContext(modelContainer)

    public init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    static let log = Logger(subsystem: "app.topset.Topset", category: "sync")

    /// What one pass managed.
    public enum Outcome: Sendable, Equatable {
        /// Everything due was sent; `remaining` entries wait for their retry time.
        case sent(count: Int, remaining: Int)
        /// The server wants a fresh sign-in; nothing more is tried until then.
        case needsSignIn
    }

    /// When programs and custom exercises were last read from the server.
    var pulledLibraryAt: Date?
    /// When workouts changed elsewhere were last read from the server.
    var pulledChangesAt: Date?
    /// A restore is bringing the lifter's workouts back, so reading them all again waits for it.
    var isRestoring = false
    /// When friends' pages, runs together and last month's awards were last read.
    var pulledFriendDetailsAt: Date?
    var pulledPeopleAt: Date?
    /// What the last read left on the phone; nil asks for everything whole.
    var heldParts: HeldParts?
    /// Lifts in workouts that arrived from the server, whose figures need working out again.
    var pulledLifts: Set<String> = []
    /// The server accepted a change for the lifter, so programs are read again before this pass ends.
    var libraryIsBehind = false
    /// Changes to one day that arrived from the server, for the workout running that day.
    var pulledChanges: [PulledChange] = []
    /// Workouts this pass sent, which it needn't read back.
    var sentWorkouts: Set<String> = []
    /// Workouts missing their program day were looked for this launch.
    var linkedProgramDays = false

    /// Sends every entry that is due, in kind order and oldest first within a
    /// kind, then reads what changed on the server. Stops at the first
    /// sign-in problem, and once Topset can't be reached.
    public func drain(using api: TopsetAPI, athleteID: AthleteID, now: Date = .now) async -> Outcome {
        let queued =
            Diagnostics.attempt {
                try modelContext.fetch(FetchDescriptor<OutboxEntry>(sortBy: [SortDescriptor(\.createdAt)]))
            } ?? []
        let due = queued.enumerated().sorted { ($0.element.kind.order, $0.offset) < ($1.element.kind.order, $1.offset) }
            .map(\.element)
        var sent = 0
        var misses = 0
        sentWorkouts = []
        for batch in Self.batches(of: due.filter { $0.notBefore <= now }) {
            let tries = batch.map { (entry: $0, key: $0.key, revision: $0.revision) }
            let failures = await send(batch, using: api, athleteID: athleteID, now: now)
            let accepted = tries.filter { failures[$0.key] == nil }
            acknowledge(Dictionary(accepted.map { ($0.key, $0.revision) }, uniquingKeysWith: { first, _ in first }))
            sent += accepted.count
            if failures.values.contains(where: { $0 as? APIError == .unauthorized }) {
                save()
                return .needsSignIn
            }
            if let stop = failures.values.first(where: { Outbox.isCancellation($0) || Task.isCancelled }) {
                // The pass was stopped, not refused: the changes wait, due as before, with no penalty.
                Self.log.info("Sync pass stopped: \(String(describing: stop), privacy: .public)")
                break
            }
            for (entry, key, _) in tries {
                if let error = failures[key] { postpone(entry, after: error, now: now) }
            }
            // Down, not one change's trouble: ask no more of it now, reads included.
            misses = Self.missed(batch, failures) ? misses + 1 : 0
            if misses == Self.missesBeforeStopping {
                save()
                holdBack(until: batch.map(\.notBefore).min() ?? now)
                return .sent(count: sent, remaining: waitingCount())
            }
        }
        guard !Task.isCancelled else {
            save()
            return .sent(count: sent, remaining: waitingCount())
        }
        // What a change did on the server may touch any part.
        if sent > 0 { heldParts = nil }
        guard await readServer(using: api, now: now) else {
            save()
            return .needsSignIn
        }
        save()
        return .sent(count: sent, remaining: waitingCount())
    }

    func send(_ entry: OutboxEntry, using api: TopsetAPI, athleteID: AthleteID, now: Date) async throws {
        switch entry.kind {
        case .putSession:
            try await sendWorkout(entry.recordID, using: api, athleteID: athleteID, now: now)
        case .deleteSession:
            guard let id = SessionID(rawValue: entry.recordID) else { return }
            try await api.deleteSession(id)
            forgetAgreed(entry.recordID)
        case .acceptProposal, .rejectProposal:
            try await sendDecision(entry, using: api)
        case .undoChange:
            try await sendUndo(of: entry.recordID, using: api)
        case .putProgram:
            try await sendProgram(entry.recordID, using: api)
        case .deleteProgram:
            guard let id = ProgramID(rawValue: entry.recordID) else { return }
            try await api.deleteProgram(id)
        case .putExercise:
            try await sendExercise(entry.recordID, using: api)
        case .deleteExercise:
            guard let id = CustomExerciseID(rawValue: entry.recordID) else { return }
            try await api.deleteExercise(id)
        case .putMetrics:
            try await sendMetrics(using: api)
        case .putProfile, .putSettings, .putGym, .deleteGym, .putConnection, .deleteConnection, .putFeedback:
            try await sendProfile(entry, using: api)
        case .putHomeLayout, .putGoal, .postInsightEvent, .deleteSuppression:
            try await sendHome(entry, using: api)
        case .putFriendSharing, .removeFriend, .blockFriend, .unblockFriend, .reportFriend,
            .askFriend, .acceptFriendAsk, .declineFriendAsk,
            .declineChallenge, .pauseChallenge, .leaveChallenge, .playChallenge, .putAutomatic, .putPhoto,
            .deletePhoto:
            try await sendFriends(entry, using: api)
        case .putProgramLink, .joinProgram, .leaveProgram:
            try await sendTogether(entry, using: api)
        case .putLinkPicture, .putWorkoutLink:
            try await sendLink(entry, using: api)
        }
    }

    /// Copies the server's drafts to the phone: new ones arrive, and ones the
    /// AI withdrew or that expired close. A draft the lifter decided on this
    /// phone keeps that decision until the server has heard it.
    func take(_ drafts: ProposalList) {
        Diagnostics.reportUnreadable(drafts.unreadable, area: "sync.proposals")
        let records = drafts.proposals
        let local = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<Proposal>()) } ?? []
        let byID = Dictionary(local.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let notify =
            Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<Preferences>()) }?.first?.notifyAIDrafts
            ?? true
        for record in records {
            guard let existing = byID[record.id.rawValue] else {
                if record.status == .accepted, record.createdAt > Date.now.addingTimeInterval(-86_400) {
                    libraryIsBehind = true
                }
                modelContext.insert(Proposal(record))
                // A phone restoring gets every old draft at once; only a fresh, pending one is news.
                if record.status == .pending, record.createdAt > Date.now.addingTimeInterval(-86_400) {
                    let message = AppNotifications.draft(
                        author: record.author.name, title: record.title, proposalID: record.id.rawValue)
                    AppNotifications.draftArrived(message, id: record.id.rawValue, enabled: notify)
                }
                continue
            }
            guard existing.decidedAt == nil || record.status != .pending else { continue }
            if existing.decidedAt == nil, record.status == .accepted { libraryIsBehind = true }
            existing.update(from: record)
        }
    }

    func save() {
        do {
            try modelContext.save()
        } catch {
            Self.log.error("Could not save the outbox: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "sync.save")
        }
    }
}
