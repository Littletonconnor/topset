import Foundation
import SwiftData

/// Counts what an export would hold, off the main actor, so the range menu
/// and the month wheel never wait on a walk through years of sets.
@ModelActor
public actor ExportCounter {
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

    /// Walks the relationships unsorted: order doesn't change a count.
    public func count(_ range: DateInterval?) -> Summary {
        let status = Workout.Status.completed.rawValue
        let start = range?.start ?? .distantPast
        let end = range?.end ?? .distantFuture
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status && $0.startedAt >= start && $0.startedAt < end },
            sortBy: [SortDescriptor(\.startedAt)])
        let workouts = (try? modelContext.fetch(descriptor)) ?? []
        let sets = workouts.reduce(0) { total, workout in
            total + workout.exercises.reduce(0) { $0 + $1.sets.count(where: \.isLogged) }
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
        return (try? modelContext.fetch(descriptor))?.first?.startedAt
    }
}
