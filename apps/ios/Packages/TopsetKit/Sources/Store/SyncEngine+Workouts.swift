import APIClient
import Contracts
import Foundation
import SwiftData

/// Keeping one workout the same on every phone that holds it. Each save names
/// the revision it was made on; when another phone saved since, both sets of
/// changes are put together here and sent, so neither phone loses a set.
extension SyncEngine {
    /// Saves in a row another phone may get in before this one waits its turn.
    static let mergeTries = 4

    /// Sends a workout as it stands. One deleted since it was queued has nothing left to send.
    func sendWorkout(_ id: String, using api: TopsetAPI, athleteID: AthleteID, now: Date) async throws {
        for _ in 0..<Self.mergeTries {
            guard let record = try outgoing(id, athleteID: athleteID) else { return }
            // Whatever stops the answer, even the app closing, the server may have this copy; `agree` clears it.
            let kept = keepUnanswered(record)
            do {
                let rev = try await api.putSession(record, base: base(of: record, now: now))
                sentWorkouts.insert(id)
                agree(on: record, rev: rev)
                save()
                return
            } catch APIError.rejected(status: TopsetAPI.changedSinceBase, message: _) {
                if let kept { modelContext.delete(kept) }
                guard let theirs = try await api.session(record.id) else {
                    // Deleted meanwhile: the next try brings it back.
                    forgetAgreed(id)
                    continue
                }
                guard await takeIn(theirs) else { break }
            }
        }
        // Another phone keeps saving first, or its changes couldn't be written here: this change waits a moment.
        throw APIError.unavailable(status: TopsetAPI.changedSinceBase)
    }

    /// Workouts this phone already holds that changed on another: `records`
    /// are the server's copies. A change made here meanwhile is kept: it was
    /// queued as it was made. One never agreed on, kept since before phones
    /// agreed on copies, is sent if it holds a set the server lacks.
    func takeInHeld(_ records: [SessionRecord], now: Date) async {
        let waiting = pendingRecordIDs(.putSession)
        let deleted = pendingRecordIDs(.deleteSession)
        for record in records where record.status != .discarded {
            let id = record.id.rawValue
            let known = agreed(on: id)?.rev
            // One never agreed on and still to be sent sorts itself out when it is.
            guard (known ?? -1) < record.meta.rev, !deleted.contains(id), known != nil || !waiting.contains(id),
                holds(id)
            else { continue }
            guard await takeIn(record) else { continue }
            if known == nil, let mine = held(id, athleteID: record.meta.athleteId),
                mine.trained.exercises != record.trained.exercises
            {
                Outbox.enqueue(.putSession, recordID: id, in: modelContext, at: now)
            }
        }
        save()
    }

    /// The workout running here, read every pass, so a set logged on another
    /// phone shows up within the minute. Skipped when this pass just sent it.
    func pullRunning(using api: TopsetAPI, now: Date) async throws {
        let running = Workout.Status.inProgress.rawValue
        let descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.statusRaw == running })
        for id in try ModelContext(modelContainer).fetch(descriptor).map(\.id)
        where !sentWorkouts.contains(id) && agreed(on: id) != nil {
            guard let sessionID = SessionID(rawValue: id), let theirs = try await api.session(sessionID) else {
                continue
            }
            await takeInHeld([theirs], now: now)
        }
    }

    /// Puts the server's copy together with this phone's on the main actor,
    /// where every tap writes, then agrees on it. In that order: were the app
    /// to stop between the two, the next pass would only do it again. False
    /// when it could not be written, and nothing was agreed.
    private func takeIn(_ theirs: SessionRecord) async -> Bool {
        let base = theirs.heard(
            of: unanswered(theirs.id.rawValue).compactMap(\.record), agreed: agreed(on: theirs.id.rawValue)?.record)
        if let mine = held(theirs.id.rawValue, athleteID: theirs.meta.athleteId),
            SessionMerge(base: base, mine: mine, theirs: theirs).merged.trained == mine.trained
        {
            // Nothing new for this phone, so the main actor is left alone.
            agree(on: theirs, rev: theirs.meta.rev)
            save()
            return true
        }
        let container = modelContainer
        let touched = await MainActor.run {
            WorkoutLog(context: container.mainContext).takeIn(theirs, base: base)
        }
        guard let touched else { return false }
        agree(on: theirs, rev: theirs.meta.rev)
        save()
        pulledLifts.formUnion(touched)
        Diagnostics.note("workout merged", area: "sync", ["exercises": .int(touched.count)])
        return true
    }

    // MARK: What was agreed

    /// What a save of `record` is made on. A workout never agreed on is new;
    /// an old one, kept since before phones agreed on copies or brought in
    /// from another app, replaces what is stored, as it always did.
    private func base(of record: SessionRecord, now: Date) -> SessionBase {
        if let agreed = agreed(on: record.id.rawValue) { return .rev(agreed.rev) }
        let recent = now.addingTimeInterval(-Double(Self.recentDays) * 86_400)
        return (record.startedAt ?? .distantPast) < recent ? .any : .none
    }

    private func agreed(on id: String) -> SyncedWorkout? {
        var descriptor = FetchDescriptor<SyncedWorkout>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try modelContext.fetch(descriptor) }?.first
    }

    /// Remembers `record` as what the server holds under `rev`; with no
    /// revision (a server that doesn't say), forgets the last one. The caller saves.
    func agree(on record: SessionRecord, rev: Int?) {
        let id = record.id.rawValue
        forgetUnanswered(id)
        guard let rev, let data = Diagnostics.attempt({ try WireFormat.encoder().encode(record) }) else {
            forgetAgreed(id)
            return
        }
        if let agreed = agreed(on: id) {
            agreed.rev = rev
            agreed.recordData = data
        } else {
            modelContext.insert(SyncedWorkout(id: id, rev: rev, recordData: data))
        }
    }

    func forgetAgreed(_ id: String) {
        forgetUnanswered(id)
        guard let agreed = agreed(on: id) else { return }
        modelContext.delete(agreed)
        save()
    }

    /// The workout's sends no answer came to, oldest first.
    private func unanswered(_ id: String) -> [UnansweredSave] {
        let descriptor = FetchDescriptor<UnansweredSave>(
            predicate: #Predicate { $0.workoutID == id }, sortBy: [SortDescriptor(\.order)])
        return Diagnostics.attempt { try modelContext.fetch(descriptor) } ?? []
    }

    /// Keeps `record` before it is sent. Nil when the last send was the same,
    /// so trying again all through a long run offline keeps one copy.
    private func keepUnanswered(_ record: SessionRecord) -> UnansweredSave? {
        let id = record.id.rawValue
        let last = unanswered(id).last
        guard let data = Diagnostics.attempt({ try WireFormat.encoder().encode(record) }),
            last == nil || last?.record != Diagnostics.attempt({ try record.asSent() })
        else { return nil }
        let kept = UnansweredSave(workoutID: id, order: (last?.order ?? 0) + 1, recordData: data)
        modelContext.insert(kept)
        save()
        return kept
    }

    private func forgetUnanswered(_ id: String) {
        for sent in unanswered(id) { modelContext.delete(sent) }
    }

    // MARK: This phone's copy

    /// The workout as saved this moment, read fresh: this actor's own context
    /// may still hold it as it was before the lifter's last tap.
    private func outgoing(_ id: String, athleteID: AthleteID) throws -> SessionRecord? {
        var descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        let context = ModelContext(modelContainer)
        // The context stays until the workout's lifts and sets are read. Read outside its
        // closure: capturing the context there counts as handing it to another thread.
        defer { withExtendedLifetime(context) {} }
        guard let workout = try context.fetch(descriptor).first else { return nil }
        return SessionRecord(
            workout: workout, athleteID: athleteID, program: workout.programID.flatMap(program(id:)))
    }

    private func held(_ id: String, athleteID: AthleteID) -> SessionRecord? {
        Diagnostics.attempt { try outgoing(id, athleteID: athleteID)?.asSent() } ?? nil
    }

    private func holds(_ id: String) -> Bool {
        let descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.id == id })
        return (Diagnostics.attempt { try ModelContext(modelContainer).fetchCount(descriptor) } ?? 0) > 0
    }
}
