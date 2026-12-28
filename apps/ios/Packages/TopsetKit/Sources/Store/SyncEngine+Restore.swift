import APIClient
import Contracts
import Foundation
import SwiftData

/// Bringing an account's past workouts back onto a phone, one window of
/// dates at a time, newest first, so recent weeks show up before old years.
extension SyncEngine {
    /// What one window brought back.
    public struct RestoredPage: Sendable, Equatable {
        /// Workouts written to the phone.
        public var restored: Int
        /// The exercises in them, whose figures need working out again.
        public var touched: Set<String>
        /// The newest workout before the window, where the next page ends; nil at the first workout.
        public var earlier: String?
    }

    /// The days one page asks for.
    static let restoreWindowDays = 91
    /// A workout still running on the account that started this recently
    /// comes back running, to resume; an older one comes back finished.
    static let resumableFor: TimeInterval = 12 * 3600

    /// Reads the workouts from `restoreWindowDays` before `through` up to
    /// it, and writes each one the phone lacks. One deleted here whose
    /// delete is still queued stays deleted. A workout still in progress on
    /// the account, as when the phone died mid-workout and this is a new one,
    /// comes back too: running if it is recent and nothing runs here,
    /// otherwise finished, and that is sent so the account agrees.
    public func restorePage(through day: String, using api: TopsetAPI, now: Date = .now) async throws -> RestoredPage {
        let from = LocalDate.adding(days: -(Self.restoreWindowDays - 1), to: day)
        let page = try await api.sessions(from: from, to: day)
        let written = write(page.sessions, resuming: true, now: now)
        Diagnostics.reportUnreadable(page.unreadable, area: "sync.sessions")
        return RestoredPage(restored: written.restored, touched: written.touched, earlier: page.earlier)
    }

    /// Writes the account's workouts this phone lacks. Finished ones always;
    /// running ones only when `resuming`, as a restore does. Saves once.
    func write(_ records: [SessionRecord], resuming: Bool, now: Date) -> (restored: Int, touched: Set<String>) {
        let ids = records.map(\.id.rawValue)
        let onPhone = Diagnostics.attempt {
            try modelContext.fetch(FetchDescriptor<Workout>(predicate: #Predicate { ids.contains($0.id) }))
        }
        let known = Set((onPhone ?? []).map(\.id)).union(pendingRecordIDs(.deleteSession))
        let running = Workout.Status.inProgress.rawValue
        let runningHere = FetchDescriptor<Workout>(predicate: #Predicate { $0.statusRaw == running })
        var canResume = (Diagnostics.attempt { try modelContext.fetchCount(runningHere) } ?? 1) < 1
        var count = 0
        var touched: Set<String> = []
        // Newest first, so the workout that comes back running is the latest one.
        let newestFirst = records.sorted { ($0.startedAt ?? $0.meta.createdAt) > ($1.startedAt ?? $1.meta.createdAt) }
        for record in newestFirst where !known.contains(record.id.rawValue) {
            switch record.status {
            case .completed:
                Workout.restore(record, in: modelContext)
            case .inProgress:
                // A workout with no set logged yet has nothing to lose.
                guard resuming, record.exercises.contains(where: { !$0.sets.isEmpty }) else { continue }
                let started = record.startedAt ?? record.meta.createdAt
                if canResume, now.timeIntervalSince(started) < Self.resumableFor {
                    Workout.restore(record, as: .inProgress, in: modelContext)
                    canResume = false
                } else {
                    let workout = Workout.restore(record, in: modelContext)
                    Outbox.enqueue(.putSession, recordID: workout.id, in: modelContext, at: now)
                }
            case .discarded:
                continue
            }
            agree(on: record, rev: record.meta.rev)
            touched.formUnion(record.exercises.map(\.exerciseId))
            count += 1
        }
        save()
        return (count, touched)
    }

    /// How often the last few weeks of workouts are read, and how far back.
    static let recentInterval: TimeInterval = 15 * 60
    static let recentDays = 14

    /// Brings finished workouts logged elsewhere onto the phone: on another
    /// phone signed in to the same account, or logged by the lifter's AI. One
    /// this phone already holds takes in what changed elsewhere, and keeps
    /// what changed here.
    func pullRecent(using api: TopsetAPI, now: Date) async throws {
        if let pulledRecentAt, now.timeIntervalSince(pulledRecentAt) < Self.recentInterval { return }
        // A day ahead, so a workout logged today in a time zone ahead of this phone's comes too.
        let through = LocalDate.adding(days: 1, to: LocalDate.string(for: now))
        let from = LocalDate.adding(days: -Self.recentDays, to: through)
        let page = try await api.sessions(from: from, to: through)
        Diagnostics.reportUnreadable(page.unreadable, area: "sync.sessions")
        let written = write(page.sessions, resuming: false, now: now)
        pulledLifts.formUnion(written.touched)
        await takeInHeld(page.sessions, now: now)
        pulledRecentAt = now
        if written.restored > 0 {
            Diagnostics.note("workouts arrived", area: "sync", ["count": .int(written.restored)])
        }
    }

    /// The lifts in workouts that arrived since the last call, for their figures.
    public func takePulledLifts() -> Set<String> {
        defer { pulledLifts = [] }
        return pulledLifts
    }

    /// Each lift's best over its whole history, read here so the main actor
    /// only writes the results.
    public func bests(for exerciseIDs: Set<String>) -> [String: ExerciseBest] {
        ExerciseBests.find(for: exerciseIDs, in: modelContext)
    }

    /// Reads programs and the lifter's own exercises on the next pass, however
    /// recently they were read: a new sign-in needs them now.
    public func forgetLibraryPull() {
        pulledLibraryAt = nil
        pulledRecentAt = nil
        pulledFriendDetailsAt = nil
        heldParts = nil
    }
}

extension LocalDate {
    /// "2026-12-01" moved by `days`, counted on the calendar alone.
    static func adding(days: Int, to day: String) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
            let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])),
            let moved = calendar.date(byAdding: .day, value: days, to: date)
        else { return day }
        return string(for: moved, calendar: calendar)
    }
}
