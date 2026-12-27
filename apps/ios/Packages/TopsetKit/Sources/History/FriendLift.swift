import Contracts
import Foundation
import Store
import Training

/// A friend's lift: in weight when they share it, and otherwise in words for
/// how it moved. Plain values, tested without a screen.
nonisolated struct FriendLift: Hashable, Sendable {
    let theirs: LiftDots
    /// Every workout of the last 6 months as the lifter's own are kept, so the page and the list
    /// read the same way; nil while weights are yet to show.
    let history: ExerciseHistory?
    /// The same workouts while weights are yet to show, newest first; empty when weights show.
    let days: [PrivateDay]
    /// Nil before a set heavy enough to tell.
    let level: LiftLevel.Level?

    /// One workout from a friend whose weights are yet to show.
    nonisolated struct PrivateDay: Hashable, Sendable, Identifiable {
        /// The day, "2026-12-18".
        let id: String
        let date: Date
        /// "Stronger", "Lower" or "Same" against the workout before, or "First"; nil when the day gave no estimate.
        let change: SessionChange?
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
            self.history = history
            self.days = []
        } else {
            // 100 for the friend's first day here, so each day keeps its distance from the others.
            let values = days.compactMap { date, day in
                day.gainPct.map { (id: day.localDate, date: date, value: 100 + $0) }
            }
            theirs = Self.gain(values, since: start, now: now)
            history = nil
            self.days = Self.changes(days)
        }
        level = record.level.flatMap(LiftLevel.Level.init(rawValue:))
    }

    /// Every working set, or the heaviest from a copy saved before the server sent them all.
    private static func sets(_ day: FriendLiftDayRecord) -> [SetInput] {
        (day.sets ?? day.topSet.map { [$0] } ?? []).map { set($0.loadLb, reps: $0.reps, rpe: $0.rpe) }
    }

    /// Each day against the last one before it that gave an estimate, newest first.
    private static func changes(_ days: [(date: Date, day: FriendLiftDayRecord)]) -> [PrivateDay] {
        var before: Double?
        var changes: [PrivateDay] = []
        for (date, day) in days {
            changes.append(
                PrivateDay(
                    id: day.localDate, date: date,
                    change: day.gainPct.map { SessionChange.strength($0, before: before) }))
            before = day.gainPct ?? before
        }
        return changes.reversed()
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
