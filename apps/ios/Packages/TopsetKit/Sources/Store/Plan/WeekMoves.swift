import Contracts
import Foundation
import Training

/// What can happen to a program day this week other than running where it was
/// planned: move to a free day, join another day, or be left out. Everything
/// stays inside the program week, so next week never carries this one's work.
/// Nil for a program on any days, where nothing is ever missed.
public struct WeekMoves: Sendable {
    /// A lift counts as hard on a day from this many sets for its muscles.
    static let hardSets = 3
    /// What a missed day leaves behind when it joins another: its first two lifts, two sets each.
    static let joiningLifts = 2
    static let joiningSets = 2

    /// A day of the week the missed one's big lifts can join.
    public struct Join: Equatable, Sendable, Identifiable {
        public let day: ProgramDay
        public let date: Date
        /// The lifts that join, at the sets they run.
        public let lifts: [Prescription]
        /// About how much longer that workout gets.
        public let extraMinutes: Int

        public var id: String { day.dayKey }
    }

    let days: [ProgramDay]
    let calendar: ProgramCalendar
    let week: Int
    let today: Date
    /// The days done this week and when.
    let done: [String: Date]
    /// Every date with a finished workout, of this program or not.
    let trained: Set<Date>
    /// The date each day runs on this week, done or to do; a day left out has none.
    let runsOn: [String: Date]
    /// The lifter's time for a workout, when they set one.
    let limit: Int?
    /// The lifter's recent runs, which keep hard leg work off some days.
    let runs: TiringRuns?

    /// - Parameters:
    ///   - program: its days, its changed weeks from this one on, and recent workouts.
    ///   - limit: the lifter's minutes for a workout, nil for no limit.
    ///   - week: the program week to look at, today's unless named.
    public init?(
        _ program: WorkoutReminderPlan.Running, now: Date, limit: Int?, runs: TiringRuns? = nil, week: Int? = nil
    ) {
        let calendar = program.calendar
        let week = week ?? calendar.week(of: now)
        guard !ProgramCalendar.runsOnAnyDays(program.days), calendar.isInProgram(now) else { return nil }
        days = program.days
        self.calendar = calendar
        self.week = week
        self.limit = limit
        self.runs = runs
        today = calendar.startOfDay(now)
        trained = Set(program.log.logged.map { calendar.startOfDay($0.date) })
        let done = calendar.done(week: week, days: program.days, log: program.log)
        self.done = done
        let changes = program.changes.filter { $0.week == week }
        var runsOn: [String: Date] = [:]
        for day in program.days {
            guard let weekday = day.weekday else { continue }
            let planned = calendar.date(week: week, weekday: weekday)
            switch changes.first(where: { $0.dayKey == day.dayKey })?.kind {
            case .rest: runsOn[day.dayKey] = done[day.dayKey]
            case .moved(let to): runsOn[day.dayKey] = done[day.dayKey] ?? calendar.startOfDay(to)
            case .changed, nil: runsOn[day.dayKey] = done[day.dayKey] ?? planned
            }
        }
        self.runsOn = runsOn
    }

    /// The days whose date has gone by without a workout, earliest first.
    public var missed: [(day: ProgramDay, date: Date)] {
        days.compactMap { day in
            guard let date = runsOn[day.dayKey], done[day.dayKey] == nil, date < today else { return nil }
            return (day, date)
        }.sorted { $0.date < $1.date }
    }

    /// The dates left this week with nothing on them, today first.
    public var freeDates: [Date] {
        let taken = Set(runsOn.values).union(trained)
        return ahead.filter { !taken.contains($0) }
    }

    /// Where a day can move: every free date left this week.
    public func moves(for day: ProgramDay) -> [Date] { isToDo(day) ? freeDates : [] }

    /// The first free date whose neighbours don't train the same muscles hard,
    /// and for a leg day one clear of long and hard runs.
    public func bestMove(for day: ProgramDay) -> Date? {
        let hasLegs = Self.trainsLegs(day)
        return moves(for: day).first { date in
            neighbour(of: date, training: day) == nil
                && !(hasLegs && runs?.isTired(on: LocalDate.string(for: date)) == true)
        }
    }

    /// The workout the day before or after a date that trains the same muscles
    /// hard as this day: the one to name when a move isn't the best one.
    public func neighbour(of date: Date, training day: ProgramDay) -> ProgramDay? {
        let muscles = Self.hardMuscles(day)
        return [-1, 1].lazy.compactMap { workout(on: calendar.adding($0, to: date), besides: day) }
            .first { !Self.hardMuscles($0).isDisjoint(with: muscles) }
    }

    /// The days still to do this week that this one's first lifts can join, next first.
    public func joins(for day: ProgramDay) -> [Join] {
        guard isToDo(day) else { return [] }
        return days.compactMap { target -> Join? in
            guard target.dayKey != day.dayKey, isToDo(target), let date = runsOn[target.dayKey], date >= today
            else { return nil }
            return join(day, to: target, on: date)
        }.sorted { $0.date < $1.date }
    }

    /// The next workout, when it has room for this day's first lifts within the lifter's time.
    public func bestJoin(for day: ProgramDay) -> Join? {
        guard let next = joins(for: day).first, fits(next) else { return nil }
        return next
    }

    /// Stays in the lifter's minutes, however long the two together are.
    public func fits(_ join: Join) -> Bool {
        guard let limit else { return true }
        return ShortWorkout.wholeMinutes(Self.adding(join.lifts, to: join.day)) <= limit
    }

    private func join(_ day: ProgramDay, to target: ProgramDay, on date: Date) -> Join? {
        let has = Set(target.prescriptions.map(\.exerciseID))
        let lifts = day.prescriptions.filter { !has.contains($0.exerciseID) }.prefix(Self.joiningLifts)
            .compactMap { $0.kept(min($0.sets, Self.joiningSets)) }
        guard !lifts.isEmpty else { return nil }
        let longer =
            ShortWorkout.wholeMinutes(Self.adding(lifts, to: target)) - ShortWorkout.wholeMinutes(target)
        return Join(day: target, date: date, lifts: lifts, extraMinutes: max(5, longer))
    }

    private static func adding(_ lifts: [Prescription], to day: ProgramDay) -> ProgramDay {
        var longer = day
        longer.prescriptions += lifts
        return longer
    }

    /// Not done, and not left out for the week.
    private func isToDo(_ day: ProgramDay) -> Bool { done[day.dayKey] == nil && runsOn[day.dayKey] != nil }

    /// Today to the week's last day.
    private var ahead: [Date] {
        (0..<7).map { calendar.adding($0, to: calendar.firstDate(week: week)) }.filter { $0 >= today }
    }

    /// The program day on a date: done then, or still to come. A day missed trained nothing.
    private func workout(on date: Date, besides day: ProgramDay) -> ProgramDay? {
        guard calendar.week(of: date) == week else {
            // Next week as planned; nothing after the program's last week.
            guard date > today, calendar.isInProgram(date) else { return nil }
            let weekday = calendar.weekday(of: date)
            return days.first { $0.weekday == weekday }
        }
        return days.first { other in
            other.dayKey != day.dayKey && runsOn[other.dayKey] == date
                && (done[other.dayKey] != nil || date >= today)
        }
    }

    /// The muscle groups a day gives enough direct sets to need a day's rest after.
    static func hardMuscles(_ day: ProgramDay) -> Set<MuscleGroup> {
        var sets: [MuscleGroup: Int] = [:]
        for lift in day.prescriptions {
            let muscles = Catalog.exercise(lift.exerciseID)?.primaryMuscles ?? []
            for group in Set(muscles.compactMap { Muscle(rawValue: $0)?.group }) {
                sets[group, default: 0] += lift.sets
            }
        }
        return Set(sets.filter { $0.value >= hardSets }.keys)
    }

    /// The muscles a long run leaves tired that a squat or a hinge needs.
    static let legs: Set<MuscleGroup> = [.quads, .hamstrings, .glutes]

    /// True for a day hard enough on the legs to keep away from a long run.
    static func trainsLegs(_ day: ProgramDay) -> Bool { !hardMuscles(day).isDisjoint(with: legs) }

    /// True for a lift that trains them directly.
    static func isLegLift(_ lift: Prescription) -> Bool {
        let muscles = Catalog.exercise(lift.exerciseID)?.primaryMuscles ?? []
        return !legs.isDisjoint(with: muscles.compactMap { Muscle(rawValue: $0)?.group })
    }
}

extension ProgramCalendar {
    /// A date some days on, at midnight.
    func adding(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }
}
