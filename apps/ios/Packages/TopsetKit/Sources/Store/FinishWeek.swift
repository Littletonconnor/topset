import Contracts
import Foundation
import SwiftData

/// The week a finished workout fills, read once when Workout complete opens:
/// each day lifted or planned, days lifted of days planned, whether the
/// program has a deload this week, and how many workouts the lifter has
/// finished in all. Days count, never a streak: a rest day costs nothing.
public struct FinishWeek: Equatable, Sendable {
    public struct Day: Identifiable, Equatable, Sendable {
        public let date: Date
        /// "M", "T", "W".
        public let letter: String
        public let isToday: Bool
        public let lifted: Bool
        public let planned: Bool
        public var id: Date { date }

        public init(date: Date, letter: String, isToday: Bool, lifted: Bool, planned: Bool) {
            self.date = date
            self.letter = letter
            self.isToday = isToday
            self.lifted = lifted
            self.planned = planned
        }
    }

    public let days: [Day]
    /// Days lifted this week; two workouts on one day count once.
    public let lifted: Int
    /// Days the running program plans this week: its set days, or the N of an
    /// any-days plan. Nil with no program, or before it starts.
    public let planned: Int?
    /// The program runs a deload this week.
    public let deload: Bool
    /// Finished workouts in all, the one just finished included.
    public let lifetime: Int

    public init(days: [Day], planned: Int?, deload: Bool, lifetime: Int) {
        self.days = days
        lifted = days.count(where: \.lifted)
        self.planned = planned
        self.deload = deload
        self.lifetime = lifetime
    }

    /// The planned days still to come after today, not yet lifted.
    public var plannedAhead: [Day] {
        guard let today = days.firstIndex(where: \.isToday) else { return [] }
        return days[(today + 1)...].filter { $0.planned && !$0.lifted }
    }

    /// Reads this week's finished workouts, the active program's plan and the
    /// lifetime count: three small reads, for one screen opening once.
    @MainActor
    public static func read(_ context: ModelContext, now: Date = .now) -> FinishWeek {
        let interval = WeekDays(containing: now).interval
        let workouts = (try? context.fetch(WorkoutQuery.completed(in: interval))) ?? []
        let week = WeekDays(containing: now, trainedOn: Set(workouts.map(\.localDate)))
        let lifetime = (try? context.fetchCount(WorkoutQuery.completed())) ?? workouts.count
        var weekdays: Set<Int> = []
        var planned: Int?
        var deload = false
        if let program = ProgramBook(context: context).activeProgram(), let plan = program.current?.plan,
            let calendar = program.calendar, calendar.hasStarted(now: now)
        {
            if ProgramCalendar.runsOnAnyDays(plan.days) {
                planned = plan.days.count
            } else {
                weekdays = Set(plan.days.compactMap { $0.weekday?.number })
                planned = weekdays.isEmpty ? nil : weekdays.count
            }
            deload = plan.deload?.weeks.contains(calendar.week(of: now)) ?? false
        }
        let days = week.days.enumerated().map { index, day in
            Day(
                date: day.date, letter: day.letter, isToday: day.isToday, lifted: day.trained,
                planned: weekdays.contains(index + 1))
        }
        return FinishWeek(days: days, planned: planned, deload: deload, lifetime: lifetime)
    }
}
