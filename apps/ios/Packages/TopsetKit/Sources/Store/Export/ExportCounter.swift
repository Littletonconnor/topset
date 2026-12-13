import Foundation
import SwiftData
import os

/// Counts what an export would hold, off the main actor, so the range menu
/// and the month wheel never wait on a walk through years of sets.
@ModelActor
public actor ExportCounter {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "export")

    /// The workouts and logged sets in a range, the dates they span, and,
    /// when the range is empty, when the last workout was.
    public struct Summary: Equatable, Sendable {
        /// The range these numbers are for, so a screen can tell a stale count.
        public var range: DateInterval?
        public var workouts: Int
        public var sets: Int
        public var first: Date?
        public var last: Date?
        public var lastWorkout: Date?

        public init(
            range: DateInterval?, workouts: Int, sets: Int, first: Date?, last: Date?, lastWorkout: Date? = nil
        ) {
            self.range = range
            self.workouts = workouts
            self.sets = sets
            self.first = first
            self.last = last
            self.lastWorkout = lastWorkout
        }
    }

    /// Counts the logged sets in the store, never by walking each workout's
    /// lifts and sets: faulting thousands of rows one by one took over a
    /// second for two years of training. Nil when the store can't be read;
    /// the failure is logged and reported.
    public func count(_ range: DateInterval?) -> Summary? {
        let status = Workout.Status.completed.rawValue
        let start = range?.start ?? .distantPast
        let end = range?.end ?? .distantFuture
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status && $0.startedAt >= start && $0.startedAt < end },
            sortBy: [SortDescriptor(\.startedAt)])
        let workouts: [Workout]
        let sets: Int
        do {
            workouts = try modelContext.fetch(descriptor)
            let ids: [String?] = workouts.map(\.id)
            sets = try modelContext.fetchCount(
                FetchDescriptor<WorkoutSet>(
                    predicate: #Predicate { $0.completedAt != nil && ids.contains($0.exercise?.workout?.id) }))
        } catch {
            Self.log.error("Could not count an export: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "settings.export")
            return nil
        }
        return Summary(
            range: range, workouts: workouts.count, sets: sets, first: workouts.first?.startedAt,
            last: workouts.last?.startedAt, lastWorkout: workouts.isEmpty ? lastWorkout() : nil)
    }

    private func lastWorkout() -> Date? {
        let status = Workout.Status.completed.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status }, sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        do {
            return try modelContext.fetch(descriptor).first?.startedAt
        } catch {
            Self.log.error("Could not read the last workout: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "settings.export")
            return nil
        }
    }
}
