import Contracts
import Foundation
import Store
import Training

/// A friend's lift: in weight when they share it, and otherwise in percent of
/// their first workout in the range. Plain values, tested without a screen.
nonisolated struct FriendLift: Hashable, Sendable {
    let theirs: LiftDots
    /// Every workout of the last 6 months, newest first.
    let workouts: [Workout]
    /// Those workouts as the lifter's own are kept, so they list the same way; nil while weights are private.
    let history: ExerciseHistory?
    /// "Strength up 4% since Nov 2", over workouts listed in percent; nil when weights show.
    let progress: String?
    /// Nil before a set heavy enough to tell.
    let level: LiftLevel.Level?

    /// One workout with the lift.
    nonisolated struct Workout: Hashable, Sendable, Identifiable {
        /// The day, "2026-12-18".
        let id: String
        let date: Date
        /// Its working sets; nil while the friend keeps weights private.
        let sets: SetLine?
        /// "+4.5%" on the first of them, "First" on that one and "Same" on a day level with it; nil when
        /// weights show, or the day gave no estimate.
        let gain: String?
    }

    private typealias Day = (id: String, date: Date, value: Double)

    /// How each is turned into dots: a weight and reps, so an easy day reads as one here too.
    private static let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    init(_ record: FriendLiftHistoryRecord, since start: Date, now: Date = .now) {
        let days = record.days.compactMap { day in
            LocalDate.date(from: day.localDate).map { (date: $0, day: day) }
        }
        if record.weights {
            let history = ExerciseHistory(
                days.map { date, day in (id: day.localDate, date: date, sets: Self.sets(day)) }
                    .filter { !$0.sets.isEmpty }, traits: Self.traits)
            theirs = LiftDots(history, since: start, now: now)
            workouts = history.sessions.map {
                Workout(id: $0.id, date: $0.date, sets: SetLine($0.sets), gain: nil)
            }
            self.history = history
            progress = nil
        } else {
            // 100 for the friend's first day here, so each day keeps its distance from the others.
            let values = days.compactMap { date, day in
                day.gainPct.map { (id: day.localDate, date: date, value: 100 + $0) }
            }
            theirs = Self.gain(values, since: start, now: now)
            // The list goes back further than a short range, so it counts from its own first workout.
            let all = Self.gain(values, since: .distantPast, now: now)
            let gains = Dictionary(all.dots.map { ($0.id, all.gainText($0)) }) { first, _ in first }
            workouts = days.reversed().map { date, day in
                Workout(id: day.localDate, date: date, sets: nil, gain: gains[day.localDate])
            }
            history = nil
            progress = Self.progress(all)
        }
        level = record.level.flatMap(LiftLevel.Level.init(rawValue:))
    }

    /// Every working set, or the heaviest from a copy saved before the server sent them all.
    private static func sets(_ day: FriendLiftDayRecord) -> [SetInput] {
        (day.sets ?? day.topSet.map { [$0] } ?? []).map { set($0.loadLb, reps: $0.reps, rpe: $0.rpe) }
    }

    /// "Strength up 4% since Nov 2", "Same strength since Nov 2", or nil with one workout to go by.
    private static func progress(_ lift: LiftDots) -> String? {
        guard lift.line.count > 1, let first = lift.line.first, let now = lift.now else { return nil }
        let since = ExerciseScreen.since(first.date)
        let size = lift.measure.number(abs(now)).replacing("+", with: "")
        if now == 0 { return String(localized: "Same strength \(since)") }
        return now > 0
            ? String(localized: "Strength up \(size) \(since)") : String(localized: "Strength down \(size) \(since)")
    }

    private static func set(_ load: Double, reps: Int, rpe: Int?) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: rpe.map(Double.init))
    }

    /// Percent from the first full workout in the range, to a tenth.
    private static func gain(_ days: [Day], since start: Date, now: Date) -> LiftDots {
        let history = ExerciseHistory(
            days.map { (id: $0.id, date: $0.date, sets: [set($0.value, reps: 1, rpe: nil)]) }, traits: traits)
        let light = history.lightIDs
        let shown = days.filter { $0.date >= start }
        let first = (shown.first { !light.contains($0.id) } ?? shown.first)?.value ?? 1
        let dots = days.map { day in
            LiftDots.Dot(
                id: day.id, date: day.date, value: ((day.value / first - 1) * 1000).rounded() / 10, sets: "",
                isLight: light.contains(day.id))
        }
        return LiftDots(.gain, dots, since: start, frequency: LiftFrequency(history, since: start, now: now))
    }
}

nonisolated extension FriendLift {
    /// Builds the chart off the main actor.
    @concurrent
    static func make(_ record: FriendLiftHistoryRecord, since start: Date) async -> FriendLift {
        FriendLift(record, since: start)
    }
}
