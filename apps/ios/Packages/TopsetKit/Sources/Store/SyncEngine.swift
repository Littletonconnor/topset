import APIClient
import Contracts
import Foundation
import SwiftData
import os

/// Sends the outbox to the API, oldest first, on its own database context so
/// the main thread never waits on a request or a fetch (RFC 0008, part 4).
@ModelActor
public actor SyncEngine {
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
    /// When the last few weeks of workouts were last read from the server.
    var pulledRecentAt: Date?
    /// Lifts in workouts that arrived from the server, whose figures need working out again.
    var pulledLifts: Set<String> = []
    /// Workouts missing their program day were looked for this launch.
    var linkedProgramDays = false

    /// Sends every entry that is due, in kind order and oldest first within a
    /// kind, then reads what changed on the server. Stops at the first
    /// sign-in problem.
    public func drain(using api: TopsetAPI, athleteID: AthleteID, now: Date = .now) async -> Outcome {
        let queued =
            (try? modelContext.fetch(FetchDescriptor<OutboxEntry>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        let due = queued.enumerated().sorted { ($0.element.kind.order, $0.offset) < ($1.element.kind.order, $1.offset) }
            .map(\.element)
        var sent = 0
        for entry in due where entry.notBefore <= now {
            let key = entry.key
            let revision = entry.revision
            do {
                try await send(entry, using: api, athleteID: athleteID)
                acknowledge(key: key, revision: revision)
                sent += 1
            } catch APIError.unauthorized {
                save()
                return .needsSignIn
            } catch  where Outbox.isCancellation(error) || Task.isCancelled {
                // The pass was stopped, not refused: the change waits, due as before, with no penalty.
                Self.log.info("Sync pass stopped: \(String(describing: error), privacy: .public)")
                break
            } catch {
                entry.attempts += 1
                let failure = Outbox.failure(for: error)
                entry.lastError = failure.rawValue
                // A refusal won't change by resending; look again tomorrow in case the server does.
                let wait = failure == .refused ? 86_400 : Outbox.backoff(attempts: entry.attempts)
                entry.notBefore = now.addingTimeInterval(wait)
                Self.log.error(
                    "Sync of \(entry.key, privacy: .public) failed: \(String(describing: error), privacy: .public)")
                Diagnostics.report(error, area: "sync.\(entry.kind)")
            }
        }
        guard !Task.isCancelled else {
            save()
            return .sent(count: sent, remaining: waitingCount())
        }
        // Each read stands alone, so drafts still arrive when, say, reports fail.
        let reads: [(String, () async throws -> Void)] = [
            ("proposals", { try await self.pullProposals(using: api) }),
            ("connections", { try await self.pullConnections(using: api, now: now) }),
            ("reports", { try await self.pullReports(using: api) }),
            ("home", { try await self.pullHome(using: api, now: now) }),
            ("programs", { try await self.pullLibrary(using: api, now: now) }),
            ("workouts", { try await self.pullRecent(using: api, now: now) }),
            ("friends", { try await self.pullFriends(using: api, now: now) }),
        ]
        for (name, read) in reads {
            do {
                try await read()
            } catch APIError.unauthorized {
                save()
                return .needsSignIn
            } catch {
                Self.log.error(
                    "Could not read \(name, privacy: .public): \(String(describing: error), privacy: .public)")
                Diagnostics.report(error, area: "sync.read-\(name)")
            }
        }
        save()
        return .sent(count: sent, remaining: waitingCount())
    }

    private func send(_ entry: OutboxEntry, using api: TopsetAPI, athleteID: AthleteID) async throws {
        switch entry.kind {
        case .putSession:
            let id = entry.recordID
            var descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            // A workout deleted since it was queued has nothing left to send.
            guard let workout = try modelContext.fetch(descriptor).first,
                let record = SessionRecord(
                    workout: workout, athleteID: athleteID,
                    program: workout.programID.flatMap(program(id:)))
            else { return }
            try await api.putSession(record)
        case .deleteSession:
            guard let id = SessionID(rawValue: entry.recordID) else { return }
            try await api.deleteSession(id)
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
        case .putProfile, .putSettings, .putGym, .deleteGym, .putConnection, .deleteConnection:
            try await sendProfile(entry, using: api)
        case .putFeedback:
            // A message the lifter has since cleared from the phone has nothing left to send.
            guard let message = fetchOne(FeedbackMessage.self, id: entry.recordID), let record = message.record
            else { return }
            try await api.putFeedback(record)
        case .putHomeLayout, .putGoal, .postInsightEvent, .deleteSuppression:
            try await sendHome(entry, using: api)
        case .putFriendSharing, .cheerWorkout, .uncheerWorkout, .removeFriend, .blockFriend, .reportFriend:
            try await sendFriends(entry, using: api)
        }
    }

    /// Copies the server's drafts to the phone: new ones arrive, and ones the
    /// AI withdrew or that expired close. A draft the lifter decided on this
    /// phone keeps that decision until the server has heard it.
    func pullProposals(using api: TopsetAPI) async throws {
        let records = try await api.proposals(status: nil)
        let local = (try? modelContext.fetch(FetchDescriptor<Proposal>())) ?? []
        let byID = Dictionary(local.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let notify = (try? modelContext.fetch(FetchDescriptor<Preferences>()))?.first?.notifyAIDrafts ?? true
        for record in records {
            guard let existing = byID[record.id.rawValue] else {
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
            existing.update(from: record)
        }
    }

    /// Removes an entry the server has accepted, unless a newer change landed
    /// on it while the request was out: then it stays, due now, so the newer
    /// change is sent too. Reads through a fresh context, because this actor's
    /// own context still holds the entry as it was before the request.
    private func acknowledge(key: String, revision: Int) {
        let fresh = ModelContext(modelContainer)
        var descriptor = FetchDescriptor<OutboxEntry>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        guard let current = try? fresh.fetch(descriptor).first, current.revision == revision else { return }
        fresh.delete(current)
        do {
            try fresh.save()
        } catch {
            Self.log.error("Could not clear a sent change: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "sync.acknowledge")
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
