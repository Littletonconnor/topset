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
    /// Nil before a set heavy enough to tell.
    let level: LiftLevel.Level?

    /// One workout with the lift.
    nonisolated struct Workout: Hashable, Sendable, Identifiable {
        /// The day, "2026-12-18".
        let id: String
        let date: Date
        /// Its heaviest set; nil while the friend keeps weights private.
        let topSet: SetLine?
        /// "+4.5%" on the first of them; nil when weights show, or the day gave no estimate.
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
            theirs = LiftDots(
                Self.history(
                    days.compactMap { date, day in
                        day.topSet.map { ($0, date, day.localDate) }
                    }.map { set, date, id in
                        (id: id, date: date, set: Self.set(set.loadLb, reps: set.reps, rpe: set.rpe))
                    }), since: start, now: now)
        } else {
            // 100 for the friend's first day here, so each day keeps its distance from the others.
            theirs = Self.gain(
                days.compactMap { date, day in day.gainPct.map { (id: day.localDate, date: date, value: 100 + $0) } },
                since: start, now: now)
        }
        workouts = days.reversed().map { date, day in
            Workout(
                id: day.localDate, date: date,
                topSet: day.topSet.map { SetLine([Self.set($0.loadLb, reps: $0.reps, rpe: $0.rpe)]) },
                gain: record.weights ? nil : day.gainPct.map(LiftDots.Measure.gain.number))
        }
        level = record.level.flatMap(LiftLevel.Level.init(rawValue:))
    }

    private static func set(_ load: Double, reps: Int, rpe: Int?) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: rpe.map(Double.init))
    }

    private static func history(_ days: [(id: String, date: Date, set: SetInput)]) -> ExerciseHistory {
        ExerciseHistory(days.map { (id: $0.id, date: $0.date, sets: [$0.set]) }, traits: traits)
    }

    /// Percent from the first full workout in the range, to a tenth.
    private static func gain(_ days: [Day], since start: Date, now: Date) -> LiftDots {
        let history = history(days.map { (id: $0.id, date: $0.date, set: set($0.value, reps: 1, rpe: nil)) })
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
