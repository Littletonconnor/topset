import Foundation
import SwiftData
import Training

/// A month's workouts for History's calendar: each with the lift that says most about it, and the lifts with a new best
/// on each day.
public struct TrainedMonth: Equatable, Sendable {
    public struct Row: Identifiable, Equatable, Sendable {
        public let id: String
        /// "2026-12-22", the day it opens.
        public let key: String
        public let date: Date
        /// "Upper".
        public let name: String
        /// The lift with a new best, or the first one.
        public let exerciseID: String
        /// "Barbell Bench Press 230 × 6".
        public let lead: String
        public let isBest: Bool
    }

    /// Newest first.
    public var rows: [Row] = []
    /// The lifts with a new best on each day that has one.
    public var bests: [String: Set<String>] = [:]

    public init() {}

    static func build(_ context: ModelContext, in interval: DateInterval, calendar: Calendar = .iso) -> TrainedMonth {
        var month = TrainedMonth()
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
        guard !workouts.isEmpty else { return month }
        month.bests = bests(context, in: interval, calendar: calendar)
        month.rows = workouts.map { row($0, bests: month.bests[$0.localDate] ?? []) }
        return month
    }

    /// A new best is the best in six months, as on a recap and the Friends page.
    static func bests(_ context: ModelContext, in interval: DateInterval, calendar: Calendar = .iso) -> [String:
        Set<String>]
    {
        let from =
            calendar.date(byAdding: .day, value: -TrainingRecap.historyDays, to: interval.start) ?? interval.start
        let sets = TrainingRecap.workSets(context, in: DateInterval(start: from, end: interval.end))
        return TrainingRecap.bestsByDay(
            TrainingRecap.days(sets), from: LocalDate.string(for: interval.start, calendar: calendar))
    }

    private static func row(_ workout: Workout, bests: Set<String>) -> Row {
        let done = workout.orderedExercises.filter { $0.sets.contains(where: \.isLogged) }
        let best = done.first { bests.contains($0.exerciseID) }
        let lead = best ?? done.first
        let top = lead.flatMap { lift in
            WorkoutShare.top(
                lift.exerciseID, of: lift.orderedSets.filter { $0.isLogged && $0.type.isWork }.map(\.input))
        }
        return Row(
            id: workout.id, key: workout.localDate, date: workout.startedAt, name: workout.name,
            exerciseID: lead?.exerciseID ?? "deadlift",
            lead: [lead?.name, top].compactMap(\.self).joined(separator: " "), isBest: best != nil)
    }
}

/// Reads a span of days off the main actor: its bests need the six months before it.
@ModelActor
public actor TrainedMonthReader {
    public func month(_ interval: DateInterval) -> TrainedMonth { TrainedMonth.build(modelContext, in: interval) }

    /// "2026-12-22" for each day of a span with a new best.
    public func bestDays(in interval: DateInterval) -> Set<String> {
        Set(TrainedMonth.bests(modelContext, in: interval).keys)
    }

    /// The lifts with a new best on one day.
    public func bests(on day: DateInterval) -> Set<String> {
        TrainedMonth.bests(modelContext, in: day).values.reduce(into: []) { $0.formUnion($1) }
    }
}
