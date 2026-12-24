import Contracts
import Foundation
import Store
import Training

/// A friend's lift beside the lifter's own, both measured the same way: in
/// weight when the friend shares it, and otherwise in percent of each one's
/// first workout in the range. Plain values, tested without a screen.
nonisolated struct FriendLift: Hashable, Sendable {
    let theirs: LiftDots
    /// The lifter's own, drawn behind; nil with no workouts in the range.
    let own: LiftDots?
    /// "205 lb × 6"; nil while the friend keeps weights private.
    let lastTime: String?
    /// "Intermediate"; nil before a set heavy enough to tell.
    let level: String?

    private typealias Day = (id: String, date: Date, value: Double)

    /// How each is turned into dots: a weight and reps, so an easy day reads as one for both.
    private static let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    init(_ record: FriendLiftHistoryRecord, own history: ExerciseHistory, since start: Date, now: Date = .now) {
        let days = record.days.compactMap { day in
            LocalDate.date(from: day.localDate).map { (date: $0, day: day) }
        }
        let mine: LiftDots
        if record.weights {
            theirs = LiftDots(
                Self.history(
                    days.compactMap { date, day in
                        day.topSet.map { ($0, date, day.localDate) }
                    }.map { set, date, id in
                        (id: id, date: date, set: Self.set(set.loadLb, reps: set.reps, rpe: set.rpe))
                    }), since: start, now: now)
            mine = LiftDots(history, since: start, now: now)
        } else {
            // 100 for the friend's first day here, so each day keeps its distance from the others.
            theirs = Self.gain(
                days.compactMap { date, day in day.gainPct.map { (id: day.localDate, date: date, value: 100 + $0) } },
                since: start, now: now)
            mine = Self.gain(
                history.sessions.reversed().compactMap { session in
                    session.e1rmLb.map { (id: session.id, date: session.date, value: $0) }
                }, since: start, now: now)
        }
        own = mine.dots.isEmpty || mine.measure != theirs.measure ? nil : mine
        lastTime = record.days.last?.topSet.map {
            SetLine([Self.set($0.loadLb, reps: $0.reps, rpe: $0.rpe)]).text
        }
        level = record.level.flatMap(LiftLevel.Level.init(rawValue:)).map { $0.rawValue.capitalized }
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
    /// Builds both charts off the main actor.
    @concurrent
    static func make(
        _ record: FriendLiftHistoryRecord, own history: ExerciseHistory, since start: Date
    ) async -> FriendLift {
        FriendLift(record, own: history, since: start)
    }
}
