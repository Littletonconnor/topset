import APIClient
import Contracts
import Foundation
import SwiftData

/// Workouts that changed elsewhere: logged on another phone or by the
/// lifter's AI, edited, or deleted, however long ago they were trained. Each
/// read asks for what changed since the last one, so none is missed for being old.
extension SyncEngine {
    /// How often what changed is read while the app is open.
    static let changesInterval: TimeInterval = 5 * 60
    /// How far back a server from before the list of changes is asked.
    static let recentDays = 14

    /// Where the last read ended, kept in the database beside the workouts it
    /// brought, so the two are saved, and wiped, together.
    struct ChangesMark: Codable, Equatable {
        /// The row it is kept in: no workout has this id.
        static let id = "changes"

        var marker: String
        /// The build that couldn't read some of the workouts. A newer one starts over, to bring them in.
        var unreadIn: String?
    }

    /// Reads what changed and writes it here. A phone that never asked reads
    /// every workout, one page a pass. One it already holds takes in what
    /// changed elsewhere, and keeps what changed here.
    func pullChanges(using api: TopsetAPI, now: Date, build: String = SyncEngine.build) async throws {
        if let pulledChangesAt, now.timeIntervalSince(pulledChangesAt) < Self.changesInterval { return }
        let kept = changesMark()
        // A restore under way brings them all, and says where to go on from.
        guard kept != nil || !isRestoring else { return }
        let from = kept?.unreadIn.map { $0 == build } == false ? nil : kept
        guard let page = try await changes(since: from, using: api) else {
            try await pullWindow(using: api, now: now)
            pulledChangesAt = now
            return
        }
        Diagnostics.reportUnreadable(page.unreadable, area: "sync.sessions")
        await take(page.sessions, now: now)
        await takeAway(page.deleted)
        keep(ChangesMark(marker: page.marker, unreadIn: page.unreadable > 0 ? build : from?.unreadIn))
        save()
        pulledChangesAt = page.more ? nil : now
    }

    /// One page, or nil from a server without the list. A marker the server refuses is forgotten: the next pass
    /// starts over.
    private func changes(since mark: ChangesMark?, using api: TopsetAPI) async throws -> SessionChangesPage? {
        do {
            return try await api.sessionChanges(since: mark?.marker)
        } catch APIError.rejected(status: 400, message: let message) {
            forgetAgreed(ChangesMark.id)
            throw APIError.rejected(status: 400, message: message)
        }
    }

    /// The last few weeks by date, from a server that can't say what changed.
    private func pullWindow(using api: TopsetAPI, now: Date) async throws {
        // A day ahead, so a workout logged today in a time zone ahead of this phone's comes too.
        let through = LocalDate.adding(days: 1, to: LocalDate.string(for: now))
        let from = LocalDate.adding(days: -Self.recentDays, to: through)
        let page = try await api.sessions(from: from, to: through)
        Diagnostics.reportUnreadable(page.unreadable, area: "sync.sessions")
        await take(page.sessions, now: now)
    }

    private func take(_ records: [SessionRecord], now: Date) async {
        let written = write(records, resuming: false, now: now)
        pulledLifts.formUnion(written.touched)
        await takeInHeld(records, now: now)
        if written.restored > 0 {
            Diagnostics.note("workouts arrived", area: "sync", ["count": .int(written.restored)])
        }
    }

    /// Takes away workouts deleted elsewhere. One changed here since stays: its change is on its way, and
    /// brings it back for every phone.
    private func takeAway(_ deleted: [String]) async {
        let ids = Set(deleted).subtracting(pendingRecordIDs(.putSession)).subtracting(pendingRecordIDs(.deleteSession))
        guard !ids.isEmpty else { return }
        let container = modelContainer
        let gone = await MainActor.run { WorkoutLog(context: container.mainContext).takeAway(ids) }
        guard !gone.workouts.isEmpty else { return }
        for id in gone.workouts { forgetAgreed(id) }
        pulledLifts.formUnion(gone.lifts)
        Diagnostics.note("workouts taken away", area: "sync", ["count": .int(gone.workouts.count)])
    }

    func setRestoring(_ restoring: Bool) { isRestoring = restoring }

    // MARK: The mark

    func changesMark() -> ChangesMark? {
        guard let row = agreed(on: ChangesMark.id) else { return nil }
        return Diagnostics.attempt { try JSONDecoder().decode(ChangesMark.self, from: row.recordData) }
    }

    /// Keeps the mark. The caller saves, with the workouts it stands for.
    func keep(_ mark: ChangesMark) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(mark) }) else { return }
        if let row = agreed(on: ChangesMark.id) {
            row.recordData = data
        } else {
            modelContext.insert(SyncedWorkout(id: ChangesMark.id, rev: 0, recordData: data))
        }
    }

    /// This build, as a mark names it.
    static let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
}
