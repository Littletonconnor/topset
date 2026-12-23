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

    /// The program's next workout: its name, and its day when the program sets one.
    public struct NextWorkout: Equatable, Sendable {
        public let name: String
        public let date: Date?

        public init(name: String, date: Date?) {
            self.name = name
            self.date = date
        }
    }

    /// A day trained this week, as a plate on the week's bar.
    public struct Plate: Equatable, Sendable {
        /// The day's workout, "Bench".
        public let name: String
        public let isToday: Bool
        /// A lift done before went past its best that day.
        public let newBest: Bool

        public init(name: String, isToday: Bool, newBest: Bool) {
            self.name = name
            self.isToday = isToday
            self.newBest = newBest
        }
    }

    public let days: [Day]
    /// The days lifted, oldest first.
    public let plates: [Plate]
    /// The lifter's plates go on the bar they share with friends, so they have none of their own.
    public let isShared: Bool
    /// Days lifted this week; two workouts on one day count once.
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

    public init(
        days: [Day], planned: Int?, deload: Bool, lifetime: Int, next: NextWorkout? = nil, plates: [Plate] = [],
        isShared: Bool = false
    ) {
        self.days = days
        lifted = days.count(where: \.lifted)
        self.planned = planned
        self.deload = deload
        self.lifetime = lifetime
        self.next = next
        self.plates = plates
        self.isShared = isShared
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
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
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
            deload = plan.deload?.weeks.contains(calendar.week(of: now)) ?? false
        }
        let days = week.days.enumerated().map { index, day in
            Day(
                date: day.date, letter: day.letter, isToday: day.isToday, lifted: day.trained,
                planned: weekdays.contains(index + 1))
        }
        return FinishWeek(
            days: days, planned: planned, deload: deload, lifetime: lifetime,
            next: program.flatMap { nextWorkout(in: $0, book: book, now: now) },
            plates: plates(workouts, since: interval.start, now: now, in: context),
            isShared: FriendsBook(context: context).state().map { $0.hasFriends && $0.sharing.days } ?? false)
    }

    /// The plates of any week, for its check-in.
    @MainActor
    public static func plates(from start: Date, through end: Date, in context: ModelContext) -> [Plate] {
        let after = Calendar.current.date(byAdding: .day, value: 1, to: end) ?? end
        let interval = DateInterval(start: start, end: max(start, after))
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
        return plates(workouts, since: start, now: .now, in: context)
    }

    /// One plate a day, named after the day's last workout.
    @MainActor
    private static func plates(_ workouts: [Workout], since monday: Date, now: Date, in context: ModelContext)
        -> [Plate]
    {
        let bests = bestDates(workouts, since: monday, in: context)
        let today = LocalDate.string(for: now)
        let byDay = Dictionary(grouping: workouts, by: \.localDate)
        return byDay.keys.sorted().compactMap { date in
            let done = (byDay[date] ?? []).sorted { $0.startedAt < $1.startedAt }
            return done.last.map { last in
                Plate(
                    name: last.name, isToday: date == today,
                    newBest: done.contains { workout in
                        workout.exercises.contains { bests[$0.exerciseID] == workout.startedAt }
                    })
            }
        }
    }

    /// When each lift reached its best this week. A lift first done this week
    /// is left out: a first time beats nothing.
    @MainActor
    private static func bestDates(_ workouts: [Workout], since monday: Date, in context: ModelContext)
        -> [String: Date]
    {
        let recent = FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.lastPerformedAt >= monday })
        let stats = Diagnostics.attempt { try context.fetch(recent) } ?? []
        return stats.reduce(into: [:]) { dates, stat in
            guard let best = stat.bestAt, best >= monday else { return }
            let id = stat.exerciseID
            let thisWeek = workouts.flatMap { workout in
                workout.exercises.filter { $0.exerciseID == id }.map { _ in workout.startedAt }
            }
            let ever = FetchDescriptor<WorkoutExercise>(predicate: #Predicate { $0.exerciseID == id })
            let times = Diagnostics.attempt { try context.fetchCount(ever) } ?? 0
            guard times > thisWeek.count || thisWeek.contains(where: { $0 < best }) else { return }
            dates[id] = best
        }
    }

    /// The next day still to do, from tomorrow on, where the week's moves and
    /// rest days leave it. A program on any days names the day and no date.
    @MainActor
    private static func nextWorkout(in program: Program, book: ProgramBook, now: Date) -> NextWorkout? {
        guard let running = book.running(program, now: now) else { return nil }
        if ProgramCalendar.runsOnAnyDays(running.days) {
            return running.calendar.upNext(running.days, log: running.log, from: now)
                .map { NextWorkout(name: $0.day.name, date: nil) }
        }
        let ahead = WorkoutReminderPlan(program: running, trainingDays: [], minutes: 12 * 60)
            .reminders(now: now, trainedToday: true)
        return ahead.lazy.compactMap { ahead in ahead.day.map { NextWorkout(name: $0, date: ahead.at) } }.first
    }
}
