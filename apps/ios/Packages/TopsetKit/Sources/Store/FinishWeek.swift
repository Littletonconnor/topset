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
    /// Days lifted this week; two workouts on one day count once, and a run fills none of the plan's days.
    public let lifted: Int
    /// Days the running program plans this week: its set days, or the N of an
    /// any-days plan. Nil with no program, or before it starts.
    public let planned: Int?
    /// The program runs a deload this week.
    public let deload: Bool
    /// Finished workouts in all, the one just finished included.
    public let lifetime: Int
    /// Nil with no program, or after its last workout.
    public let next: NextWorkout?
    /// This workout was the week's last one planned, and the lifter hasn't seen how the week went.
    public let isReady: Bool

    public init(
        days: [Day], planned: Int?, deload: Bool, lifetime: Int, next: NextWorkout? = nil,
        isReady: Bool = false
    ) {
        self.days = days
        lifted = days.count(where: \.lifted)
        self.planned = planned
        self.deload = deload
        self.lifetime = lifetime
        self.next = next
        self.isReady = isReady
    }

    /// The planned days still to come after today, not yet lifted.
    public var plannedAhead: [Day] {
        guard let today = days.firstIndex(where: \.isToday) else { return [] }
        return days[(today + 1)...].filter { $0.planned && !$0.lifted }
    }

    /// Reads this week's finished workouts, the active program's plan and the
    /// lifetime count, and the workout that comes next: a few small reads,
    /// for one screen opening once.
    @MainActor
    public static func read(_ context: ModelContext, now: Date = .now) -> FinishWeek {
        let interval = WeekDays(containing: now).interval
        let workouts = lifting(in: interval, context)
        let week = WeekDays(containing: now, trainedOn: Set(workouts.map(\.localDate)))
        let lifetime = Diagnostics.attempt { try context.fetchCount(WorkoutQuery.completed()) } ?? workouts.count
        var weekdays: Set<Int> = []
        var planned: Int?
        var deload = false
        let book = ProgramBook(context: context)
        let program = book.activeProgram()
        if let program, let plan = program.current?.plan,
            let calendar = program.calendar, calendar.hasStarted(now: now)
        {
            if ProgramCalendar.runsOnAnyDays(plan.days) {
                planned = plan.days.count
            } else {
                weekdays = Set(plan.days.compactMap { $0.weekday?.number })
                planned = weekdays.isEmpty ? nil : weekdays.count
            }
            let thisWeek = calendar.week(of: now)
            deload = plan.deload?.weeks.contains(thisWeek) == true && !calendar.isEasy(week: thisWeek)
        }
        let days = week.days.enumerated().map { index, day in
            Day(
                date: day.date, letter: day.letter, isToday: day.isToday, lifted: day.trained,
                planned: weekdays.contains(index + 1))
        }
        return FinishWeek(
            days: days, planned: planned, deload: deload, lifetime: lifetime,
            next: program.flatMap { nextWorkout(in: $0, book: book, now: now) },
            isReady: CheckInBuilder(context: context).hasJustEnded(at: now))
    }

    /// The finished workouts with a lift in them. Cardio is planned nowhere, so it fills no day.
    @MainActor
    private static func lifting(in interval: DateInterval, _ context: ModelContext) -> [Workout] {
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
        return workouts.filter(\.hasLift)
    }
}
