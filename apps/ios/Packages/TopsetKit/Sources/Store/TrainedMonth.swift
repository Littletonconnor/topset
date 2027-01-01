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
        /// "Barbell Bench Press 230 × 6", or "1.6 mi in 30:00" when the workout is named after its one lift.
        public let lead: String
        public let isBest: Bool
    }

    /// Newest first.
    public var rows: [Row] = []
    /// The lifts with a new best on each day that has one.
    public var bests: [String: Set<String>] = [:]
    /// A December whose year has workouts in another month too, so the year has a recap of its own.
    public var hasYear = false
    /// The lifter's first four weeks ended in this month, so it keeps the page about them.
    public var hasFirstMonth = false

    public init() {}

    static func build(_ context: ModelContext, in interval: DateInterval, calendar: Calendar = .iso) -> TrainedMonth {
        var month = TrainedMonth()
        var finished = WorkoutQuery.completed(in: interval)
        finished.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = Diagnostics.attempt { try context.fetch(finished) } ?? []
        guard !workouts.isEmpty else { return month }
        month.bests = bests(context, in: interval, calendar: calendar)
        let sets = Diagnostics.attempt { try context.fetch(WorkoutQuery.sets(in: interval)) } ?? []
        let logged = WorkoutQuery.logged(sets)
        month.rows = workouts.map { row($0, logged: logged, bests: month.bests[$0.localDate] ?? []) }
        month.hasYear = hasYear(context, month: interval.start, calendar: calendar)
        month.hasFirstMonth = hasFirstMonth(context, in: interval)
        return month
    }

    /// Whether December's year was trained in another month: one count, only on a December.
    private static func hasYear(_ context: ModelContext, month: Date, calendar: Calendar) -> Bool {
        guard calendar.component(.month, from: month) == 12 else { return false }
        let earlier = DateInterval(start: RecapPeriod.year(of: month).start, end: month)
        return (Diagnostics.attempt { try context.fetchCount(WorkoutQuery.completed(in: earlier)) } ?? 0) > 0
    }

    private static func hasFirstMonth(_ context: ModelContext, in interval: DateInterval) -> Bool {
        guard let span = FirstMonth.span(in: context), span.hasOpened(on: LocalDate.string(for: .now)),
            let last = LocalDate.date(from: span.through)
        else { return false }
        return interval.contains(last)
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

    private static func row(
        _ workout: Workout, logged: [PersistentIdentifier: [WorkoutSet]], bests: Set<String>
    ) -> Row {
        let done = workout.orderedExercises.filter { logged[$0.persistentModelID] != nil }
        let best = done.first { bests.contains($0.exerciseID) }
        let lead = best ?? done.first
        let top = lead.flatMap { lift in
            WorkoutShare.top(
                lift.exerciseID, of: (logged[lift.persistentModelID] ?? []).filter(\.type.isWork).map(\.input))
        }
        return Row(
            id: workout.id, key: workout.localDate, date: workout.startedAt, name: workout.name,
            exerciseID: lead?.exerciseID ?? "deadlift",
            lead: line(lift: lead?.name, top: top, workout: workout.name), isBest: best != nil)
    }

    /// "Back Squat 255 × 6"; only "1.6 mi in 30:00" for a workout that already goes by its one lift's name.
    static func line(lift: String?, top: String?, workout: String) -> String {
        if let top, lift == workout { return top }
        return [lift, top].compactMap(\.self).joined(separator: " ")
    }
}

/// Reads a span of days off the main actor: its bests need the six months before it.
/// A plain actor: SwiftData runs one of its model actors on the thread that calls it, and a screen calls from the main one.
public actor TrainedMonthReader {
    let modelContainer: ModelContainer
    /// Made on first use, so off the main thread.
    lazy var ownContext = ModelContext(modelContainer)

    public init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    public func month(_ interval: DateInterval) -> TrainedMonth { TrainedMonth.build(ownContext, in: interval) }

    /// "2026-12-22" for each day of a span with a new best.
    public func bestDays(in interval: DateInterval) -> Set<String> {
        Set(TrainedMonth.bests(ownContext, in: interval).keys)
    }

    /// The lifts with a new best on one day.
    public func bests(on day: DateInterval) -> Set<String> {
        TrainedMonth.bests(ownContext, in: day).values.reduce(into: []) { $0.formUnion($1) }
    }
}
