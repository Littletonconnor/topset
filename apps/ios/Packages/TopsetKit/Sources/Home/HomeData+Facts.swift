import Contracts
import Foundation
import Store
import SwiftData
import Training

/// The lines under the pinned cards' numbers: what a record beat, how a goal
/// has moved, the program's workouts week by week, and the week's nights.
nonisolated extension HomeData {
    /// How much more a record lifted than the best set before it for as many reps.
    nonisolated struct Gain: Equatable, Sendable {
        let pounds: Double
        /// The day of the set it beat.
        let since: Date
    }

    /// The last seven nights of sleep, last night's at the end.
    nonisolated struct SleepWeek: Equatable, Sendable {
        /// Minutes; nil where nothing was recorded.
        let nights: [Double?]
        /// "M" for each night, by the morning it ended.
        let letters: [String]
        /// What the lifter usually sleeps, once there are enough nights to say.
        let usual: Double?
        /// "Thursday" for the newest night recorded, when that isn't last night.
        let latestDay: String?

        var latest: Double? { nights.last { $0 != nil } ?? nil }
    }

    /// A record against the heaviest set for at least its reps in every workout
    /// before it. Nil when it isn't heavier, as with a best that came from more reps.
    static func gain(_ inputs: Inputs, record: Record?) -> Gain? {
        guard let record, let stats = inputs.stats.first(where: { $0.exerciseID == record.exerciseID }),
            let load = stats.bestLoadLb, let reps = stats.bestReps,
            Catalog.exercise(record.exerciseID)?.traits.tracking != .assistedReps
        else { return nil }
        let done = inputs.recordSets.filter { set in
            guard let workout = set.exercise?.workout else { return false }
            return set.isLogged && workout.status == .completed && workout.startedAt <= record.date
        }
        // The newest of these workouts is the one that set it.
        guard let setIt = done.compactMap({ $0.exercise?.workout?.startedAt }).max() else { return nil }
        var beaten: Gain?
        var most = 0.0
        for set in done {
            let input = set.input
            guard let day = set.exercise?.workout?.startedAt, day < setIt, input.type.isWork,
                (input.reps ?? 0) >= reps, let earlier = input.loadLb, earlier > 0, earlier >= most
            else { continue }
            // At the same weight, the last day it was lifted.
            if earlier == most, let since = beaten?.since, since >= day { continue }
            most = earlier
            beaten = Gain(pounds: load - earlier, since: day)
        }
        return beaten.flatMap { $0.pounds > 0 ? $0 : nil }
    }

    /// The running program's workouts, week by week.
    mutating func countProgram(_ inputs: Inputs, now: Date) {
        guard let source = inputs.program, let plan = source.current?.plan, let calendar = source.calendar,
            var shown = program
        else { return }
        shown.planned = plan.days.count
        shown.easyWeeks = Set(plan.deload?.weeks ?? []).union(
            (1...max(calendar.weeks, 1)).filter { calendar.isEasy(week: $0) })
        let log = ProgramLog(programID: source.id, workouts: inputs.programWorkouts ?? inputs.workouts)
        shown.done = calendar.doneByWeek(days: plan.days, log: log)
        if calendar.hasStarted(now: now) {
            let week = calendar.currentWeek(now: now)
            shown.leftThisWeek = max(0, plan.days.count - calendar.done(week: week, days: plan.days, log: log).count)
        }
        program = shown
    }

    /// Last night, the week of nights, and the weigh-ins.
    mutating func readHealth(_ inputs: Inputs, now: Date) {
        let days = inputs.health.compactMap { day in
            day.kind.map { (kind: $0, value: day.value, localDate: day.localDate) }
        }
        lastNight = LastNight(days, today: LocalDate.string(for: now))
        sleepWeek = Self.sleepWeek(days, now: now)
        sleepNights = days.count { $0.kind == .sleepMin }
        let lastWeighIns = days.filter { $0.kind == .bodyweightLb }.sorted { $0.localDate < $1.localDate }.suffix(12)
        weighIns = lastWeighIns.map(\.value)
        weighInsSince = lastWeighIns.first.flatMap { LocalDate.date(from: $0.localDate) }
        bodyweights = days.filter { $0.kind == .bodyweightLb }.sorted { $0.localDate < $1.localDate }.map {
            BodyEntry(localDate: $0.localDate, value: $0.value)
        }
    }

    /// Nil with no night recorded in the last seven.
    static func sleepWeek(_ days: [(kind: MetricKind, value: Double, localDate: String)], now: Date) -> SleepWeek? {
        let slept = Dictionary(days.filter { $0.kind == .sleepMin }.map { ($0.localDate, $0.value) }) { $1 }
        let mornings = (0..<7).reversed().compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: now) }
        let nights = mornings.map { slept[LocalDate.string(for: $0)] }
        guard let newest = nights.lastIndex(where: { $0 != nil }) else { return nil }
        let today = LocalDate.string(for: now)
        let before = slept.filter { $0.key < today }.map(\.value)
        return SleepWeek(
            nights: nights, letters: mornings.map { $0.formatted(.dateTime.weekday(.narrow)) },
            usual: before.count >= LastNight.nightsNeeded ? LastNight.median(before) : nil,
            latestDay: newest == nights.count - 1 ? nil : mornings[newest].formatted(.dateTime.weekday(.wide)))
    }

    /// The lifter's own goals, each against the lift's est. max or the last weigh-in.
    static func goals(_ goals: [LifterGoal], lifts: [String: Lift], bodyweights: [BodyEntry]) -> [GoalProgress] {
        let weighed: [GoalProgress.Point] = bodyweights.compactMap { entry in
            LocalDate.date(from: entry.localDate).map { GoalProgress.Point(date: $0, pounds: entry.value) }
        }
        return goals.filter { $0.status != .removed && !$0.isBlockGoal }.map { goal in
            let isBodyweight = goal.exerciseID == nil
            let lift = goal.exerciseID.flatMap { lifts[$0] }
            let name = goal.exerciseID.map(Catalog.name) ?? String(localized: "Body weight")
            var progress = GoalProgress(
                id: goal.id, name: name, isBodyweight: isBodyweight,
                currentLb: isBodyweight ? bodyweights.last?.value : lift?.e1rmLb, targetLb: goal.loadLb,
                reached: goal.status == .reached)
            progress.exerciseID = goal.exerciseID
            progress.change = GoalProgress.change(
                isBodyweight ? weighed : lift.map { Self.line($0) } ?? [], since: goal.createdAt)
            return progress
        }
    }

    private static func line(_ lift: Lift) -> [GoalProgress.Point] {
        zip(lift.trendDates, lift.trend).map { GoalProgress.Point(date: $0, pounds: $1) }
    }
}

/// How far a goal is: the lift's current estimated max against the target.
nonisolated struct GoalProgress: Equatable, Identifiable, Sendable {
    /// Where the number stood on a day.
    struct Point: Equatable, Sendable {
        let date: Date
        let pounds: Double
    }

    /// How far the number has moved since the goal was set.
    struct Change: Equatable, Sendable {
        /// Below zero when it went down.
        let pounds: Double
        let since: Date
    }

    let id: String
    /// "Deadlift", "Bodyweight".
    let name: String
    let isBodyweight: Bool
    let currentLb: Double?
    let targetLb: Double
    let reached: Bool
    /// The lift's catalog slug; nil for body weight.
    var exerciseID: String?
    var change: Change?

    /// From where the number stood when the goal was set, or the first one after.
    static func change(_ line: [Point], since created: Date) -> Change? {
        guard let start = line.last(where: { $0.date <= created }) ?? line.first, let end = line.last,
            end.date > start.date
        else { return nil }
        return Change(pounds: end.pounds - start.pounds, since: start.date)
    }
}
