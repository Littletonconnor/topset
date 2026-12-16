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

    /// Reads the workouts from `restoreWindowDays` before `through` up to
    /// it, and writes each finished one the phone lacks. One deleted here
    /// whose delete is still queued stays deleted.
    public func restorePage(through day: String, using api: TopsetAPI) async throws -> RestoredPage {
        let from = LocalDate.adding(days: -(Self.restoreWindowDays - 1), to: day)
        let page = try await api.sessions(from: from, to: day)
        let known = Set(((try? modelContext.fetch(FetchDescriptor<Workout>())) ?? []).map(\.id))
            .union(pendingRecordIDs(.deleteSession))
        var restored = 0
        var touched: Set<String> = []
        for record in page.sessions where record.status == .completed && !known.contains(record.id.rawValue) {
            Workout.restore(record, in: modelContext)
            touched.formUnion(record.exercises.map(\.exerciseId))
            restored += 1
        }
        save()
        if page.unreadable > 0 {
            Diagnostics.note("workouts unreadable", area: "sync", ["count": .int(page.unreadable)])
        }
        return RestoredPage(restored: restored, touched: touched, earlier: page.earlier)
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
