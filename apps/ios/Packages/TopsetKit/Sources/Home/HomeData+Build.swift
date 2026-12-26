import Contracts
import Foundation
import Store
import SwiftData
import Training

nonisolated extension HomeData {
    /// What the builder reads: the last 12 weeks of workouts, every lift's
    /// stats, the active program, Health days and the lifter's goals.
    struct Inputs {
        var workouts: [Workout]
        /// The workouts' logged sets by exercise, from one read.
        var loggedSets: [PersistentIdentifier: [WorkoutSet]]
        var totalWorkouts: Int
        var firstWorkoutAt: Date?
        var stats: [ExerciseStats]
        var program: Store.Program?
        var health: [BodyMetric]
        var goals: [LifterGoal]
        /// "2026-12-14" for each day lifted since the first of the month three
        /// months back, which can reach past the 12 weeks above, and since last
        /// January 1 while the year's recap is offered.
        var monthsLiftedOn: Set<String> = []
        /// A new lifter's first month, while Today offers it.
        var firstMonth: FirstMonth?
    }

    init(_ inputs: Inputs, now: Date) {
        self.now = now
        workouts = inputs.totalWorkouts
        firstWorkoutAt = inputs.firstWorkoutAt
        liftedOn = Set(inputs.workouts.map(\.localDate))
        cardioOnly = liftedOn.subtracting(inputs.workouts.lazy.filter(\.hasLift).map(\.localDate))
        months = (0..<3).reversed().map { MonthDays(back: $0, now: now, trainedOn: inputs.monthsLiftedOn) }
        monthsBefore = Self.monthsBefore(now: now, first: inputs.firstWorkoutAt, liftedOn: inputs.monthsLiftedOn)
        firstMonth = inputs.firstMonth
        // One look back at a time.
        recaps = firstMonth == nil ? RecapOffer.offers(now: now, trainedOn: inputs.monthsLiftedOn) : []
        let week = WeekDays(containing: now).interval
        let thisWeek = inputs.workouts.filter { week.contains($0.startedAt) }
        sessionsThisWeek = thisWeek.count(where: \.hasLift)
        let lastWeek = Self.lastWeek(inputs.workouts, now: now)
        volumeIsLastWeek = thisWeek.isEmpty && !lastWeek.isEmpty
        weekRanges = (0..<12).map { back in
            DayRange.week(containing: Calendar.iso.date(byAdding: .weekOfYear, value: -back, to: now) ?? now)
        }
        isStrength = inputs.program?.goal == .strength
        if let plan = inputs.program?.current?.plan, let calendar = inputs.program?.calendar {
            let started = calendar.hasStarted(now: now)
            // A program that starts later plans nothing yet: this week counts sessions alone.
            if started, ProgramCalendar.runsOnAnyDays(plan.days), let id = inputs.program?.id {
                let week = calendar.currentWeek(now: now)
                let log = ProgramLog(programID: id, workouts: inputs.workouts)
                let left =
                    Calendar.current.dateComponents(
                        [.day], from: calendar.startOfDay(now), to: calendar.lastDate(week: week)
                    ).day ?? 0
                anyDays = AnyDaysWeek(
                    done: calendar.done(week: week, days: plan.days, log: log).count, of: plan.days.count,
                    daysLeft: max(0, left + 1))
                plannedThisWeek = plan.days.count
            } else if started {
                let days = plan.days.compactMap { $0.weekday?.number }
                plannedWeekdays = Set(days)
                plannedThisWeek = days.count
            }
            let counted = calendar.currentWeek(now: now) - (volumeIsLastWeek ? 1 : 0)
            isDeload = started && plan.deload?.weeks.contains(counted) == true && !calendar.isEasy(week: counted)
            program = Program(
                name: plan.name, week: started ? calendar.currentWeek(now: now) : 0, weeks: calendar.weeks,
                isEasy: started && calendar.isEasy(week: calendar.currentWeek(now: now)),
                startsOn: started ? nil : calendar.firstDay)
        }
        lifts = Self.lifts(inputs.workouts, sets: inputs.loggedSets)
        liftRanking = Self.ranking(inputs.workouts, lifts: lifts)
        (volume, volumeBehindFirst) = Self.volumes(inputs, week: volumeIsLastWeek ? lastWeek : thisWeek, now: now)
        latestRecord = Self.latestRecord(inputs.stats)
        let days = inputs.health.compactMap { day in
            day.kind.map { (kind: $0, value: day.value, localDate: day.localDate) }
        }
        lastNight = LastNight(days, today: LocalDate.string(for: now))
        sleepNights = days.count { $0.kind == .sleepMin }
        let lastWeighIns = days.filter { $0.kind == .bodyweightLb }.sorted { $0.localDate < $1.localDate }.suffix(12)
        weighIns = lastWeighIns.map(\.value)
        weighInsSince = lastWeighIns.first.flatMap { LocalDate.date(from: $0.localDate) }
        bodyweights = days.filter { $0.kind == .bodyweightLb }.map {
            BodyEntry(localDate: $0.localDate, value: $0.value)
        }
        workOutWilks()
        goals = Self.goals(inputs.goals, lifts: lifts, weightLb: weighIns.last)
    }

    /// The lifter's own goals, each against the lift's est. max or the last weigh-in.
    private static func goals(_ goals: [LifterGoal], lifts: [String: Lift], weightLb: Double?) -> [GoalProgress] {
        goals.filter { $0.status != .removed && !$0.isBlockGoal }.map { goal in
            let current = goal.exerciseID.flatMap { lifts[$0]?.e1rmLb } ?? (goal.kind == "bodyweight" ? weightLb : nil)
            let name = goal.exerciseID.map(Catalog.name) ?? String(localized: "Body weight")
            return GoalProgress(
                id: goal.id, name: name, isBodyweight: goal.exerciseID == nil, currentLb: current,
                targetLb: goal.loadLb, reached: goal.status == .reached)
        }
    }

    /// Days trained in each month before this one, newest first, from the
    /// month of the first workout on; a month before it would read as zero.
    static func monthsBefore(now: Date, first: Date?, liftedOn: Set<String>, calendar: Calendar = .iso) -> [Int] {
        guard let first, let firstMonth = calendar.dateInterval(of: .month, for: first)?.start else { return [] }
        return (1...MonthChallenge.monthsCounted).compactMap { back in
            let month = MonthDays(back: back, now: now, trainedOn: liftedOn, calendar: calendar)
            guard let anchor = calendar.date(byAdding: .month, value: -back, to: now),
                let start = calendar.dateInterval(of: .month, for: anchor)?.start, start >= firstMonth
            else { return nil }
            return month.trained
        }
    }

    /// Each lift's estimated max per session, oldest first.
    static func lifts(_ workouts: [Workout], sets logged: [PersistentIdentifier: [WorkoutSet]]) -> [String: Lift] {
        var sessions: [String: [(id: String, date: Date, sets: [SetInput])]] = [:]
        var names: [String: String] = [:]
        for workout in workouts {
            for exercise in workout.exercises {
                let sets = (logged[exercise.persistentModelID] ?? []).map(\.input)
                guard !sets.isEmpty else { continue }
                sessions[exercise.exerciseID, default: []].append((workout.id, workout.startedAt, sets))
                names[exercise.exerciseID] = exercise.name
            }
        }
        return sessions.reduce(into: [String: Lift]()) { result, entry in
            guard let traits = Catalog.exercise(entry.key)?.traits else { return }
            let history = ExerciseHistory(entry.value, traits: traits)
            let points = history.sessions.reversed().compactMap { session in session.e1rmLb.map { (session.date, $0) } }
            guard let last = points.last else { return }
            let trend = history.steps(since: .distantPast).map(\.trendLb)
            result[entry.key] = Lift(
                exerciseID: entry.key, name: names[entry.key] ?? Catalog.name(entry.key), e1rmLb: trend.last ?? last.1,
                points: points.map(\.1), trend: trend, asOf: last.0,
                dates: points.map(\.0))
        }
    }

    /// The lifts with an est. max, in the most workouts first, then by name.
    static func ranking(_ workouts: [Workout], lifts: [String: Lift]) -> [String] {
        let counts = workouts.flatMap { Set($0.exercises.map(\.exerciseID)) }.reduce(into: [String: Int]()) {
            $0[$1, default: 0] += 1
        }
        return lifts.values.sorted { lhs, rhs in
            let (left, right) = (counts[lhs.exerciseID] ?? 0, counts[rhs.exerciseID] ?? 0)
            return left != right ? left > right : lhs.name < rhs.name
        }
        .map(\.exerciseID)
    }

    /// Hard sets this week per muscle group, counted as the training summary
    /// counts them (RPE 7 or more, or unrated; a secondary muscle half), each
    /// against the floor of the band the lifter's AI reads for that group. A
    /// group trained in the last four weeks but not yet this week reads 0, so
    /// a skipped muscle shows instead of dropping out. Most sets first.
    static func volume(
        _ thisWeek: [Workout], recent: [Workout], sets logged: [PersistentIdentifier: [WorkoutSet]]
    ) -> [Volume] {
        var sets: [MuscleGroup: Double] = [:]
        for exercise in thisWeek.flatMap(\.exercises) where !CardioExercises.isCardio(exercise.exerciseID) {
            let done = (logged[exercise.persistentModelID] ?? []).reduce(0) { $0 + SetMath.hardSetCredit($1.input) }
            guard done > 0, let input = Catalog.exercise(exercise.exerciseID)?.input else { continue }
            for (group, credit) in MuscleCredits(input).groups { sets[group, default: 0] += credit * done }
        }
        for exercise in recent.flatMap(\.exercises) where !CardioExercises.isCardio(exercise.exerciseID) {
            guard let input = Catalog.exercise(exercise.exerciseID)?.input,
                (logged[exercise.persistentModelID] ?? []).contains(where: { SetMath.isHardSet($0.input) })
            else { continue }
            for (group, _) in MuscleCredits(input).groups where PlanVolume.range(for: group).lowerBound > 0 {
                sets[group, default: 0] += 0
            }
        }
        return sets.sorted { ($0.value, $1.key.rawValue) > ($1.value, $0.key.rawValue) }.map {
            Volume(group: PlanReview.name($0.key), sets: $0.value, target: PlanVolume.range(for: $0.key).lowerBound)
        }
    }

    /// The workouts of the calendar week before this one.
    private static func lastWeek(_ workouts: [Workout], now: Date) -> [Workout] {
        guard let then = Calendar.iso.date(byAdding: .weekOfYear, value: -1, to: now) else { return [] }
        let interval = WeekDays(containing: then).interval
        return workouts.filter { interval.contains($0.startedAt) }
    }

    /// The counted week's sets per muscle, with the last four weeks' muscles, in both orders Home reads.
    static func volumes(_ inputs: Inputs, week: [Workout], now: Date) -> ([Volume], [Volume]) {
        let fourWeeksAgo = Calendar.iso.date(byAdding: .day, value: -28, to: now) ?? now
        let volume = Self.volume(
            week, recent: inputs.workouts.filter { $0.startedAt >= fourWeeksAgo }, sets: inputs.loggedSets)
        return (volume, behindFirst(volume))
    }

    /// The muscles furthest behind their target first; ties keep `volume`'s order, the most sets first.
    static func behindFirst(_ volume: [Volume]) -> [Volume] {
        volume.enumerated().sorted { lhs, rhs in
            let (left, right) = (lhs.element.target - lhs.element.sets, rhs.element.target - rhs.element.sets)
            return left != right ? left > right : lhs.offset < rhs.offset
        }
        .map(\.element)
    }

    /// The newest best. Bests of one workout share its time: the biggest est. max of them
    /// leads, then the first name, so the same one shows every time Today opens.
    static func latestRecord(_ stats: [ExerciseStats]) -> Record? {
        let latest = stats.filter { $0.bestAt != nil }.max { lhs, rhs in
            let (left, right) = (lhs.bestAt ?? .distantPast, rhs.bestAt ?? .distantPast)
            if left != right { return left < right }
            let (low, high) = (lhs.bestE1RMLb ?? 0, rhs.bestE1RMLb ?? 0)
            return low != high ? low < high : lhs.name > rhs.name
        }
        guard let latest, let date = latest.bestAt else { return nil }
        return Record(exerciseID: latest.exerciseID, name: latest.name, setText: latest.bestSet ?? "", date: date)
    }
}
