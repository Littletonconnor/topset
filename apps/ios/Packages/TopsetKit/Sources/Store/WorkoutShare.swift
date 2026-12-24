import Foundation
import Training

/// A finished workout as something to share: its day, length and sets, then
/// every lift once with its top set. Built from the log alone, so the summary
/// and a past day in History share the same card.
public enum WorkoutShare {
    /// One lift's logged sets, warm-ups included, the share's only input.
    public struct Lift: Hashable, Sendable {
        public var exerciseID: String
        public var name: String
        public var sets: [SetInput]
        /// A new best in this workout.
        public var isBest: Bool

        public init(exerciseID: String, name: String, sets: [SetInput], isBest: Bool = false) {
            self.exerciseID = exerciseID
            self.name = name
            self.sets = sets
            self.isBest = isBest
        }
    }

    /// A finished workout's share.
    /// - Parameter bests: the lifts with a new best in it, by catalog id.
    public static func moment(of workout: Workout, bests: Set<String>) -> ShareMoment {
        let figures = WorkoutQuery.figures(of: workout)
        let lifts = workout.orderedExercises.map { exercise in
            Lift(
                exerciseID: exercise.exerciseID, name: exercise.name,
                sets: exercise.orderedSets.filter(\.isLogged).map(\.input), isBest: bests.contains(exercise.exerciseID))
        }
        return moment(
            name: workout.name, startedAt: workout.startedAt, seconds: figures.durationSeconds, lifts: lifts)
    }

    /// "Back Squat 255 × 6 @ 8": a workout's first lift with a working set, and its top set.
    public static func lead(_ workout: Workout) -> String? {
        for exercise in workout.orderedExercises {
            let sets = exercise.orderedSets.filter(\.isLogged).map(\.input)
            let set = topSet(Lift(exerciseID: exercise.exerciseID, name: exercise.name, sets: sets))
            if !set.isEmpty { return "\(exercise.name) \(set)" }
        }
        return nil
    }

    /// - Parameter seconds: the workout's length; 0 for an imported one that has none.
    static func moment(name: String, startedAt: Date, seconds: Int, lifts: [Lift]) -> ShareMoment {
        let done = merged(lifts).filter { !working($0.sets).isEmpty }
        let lines = done.map { lift in
            ShareMoment.Line(
                name: lift.name, figure: topSet(lift), figureWithoutWeights: count(working(lift.sets).count, "set"),
                isBest: lift.isBest)
        }
        let time = seconds > 0 ? "\(max(1, Int((Double(seconds) / 60).rounded()))) min" : nil
        let sets = count(done.reduce(0) { $0 + working($1.sets).count }, "set")
        let newBests = lines.count(where: \.isBest)
        let detail = [time, sets, newBests == 0 ? nil : count(newBests, "new best")]
            .compactMap { $0 }.joined(separator: " · ")
        return ShareMoment(
            kind: .workout, kicker: startedAt.formatted(.dateTime.weekday(.wide).month(.wide).day()), title: name,
            exerciseID: done.first?.exerciseID, headline: name, headlineWithoutWeights: name,
            detail: detail, detailWithoutWeights: detail, lines: lines)
    }

    /// A lift done twice in the workout reads once, where it first came.
    private static func merged(_ lifts: [Lift]) -> [Lift] {
        lifts.reduce(into: []) { merged, lift in
            if let index = merged.firstIndex(where: { $0.exerciseID == lift.exerciseID }) {
                merged[index].sets += lift.sets
            } else {
                merged.append(lift)
            }
        }
    }

    /// The sets a workout counts: no warm-ups, minis or drops.
    private static func working(_ sets: [SetInput]) -> [SetInput] {
        sets.filter { $0.type != .warmup && !$0.type.isPart }
    }

    /// "245 × 6 @ 8", "+25 × 8", "12 reps @ 9", "0:45" or "500 m in 1:58":
    /// the heaviest set and the most done with it, or the least help on an assisted lift.
    static func topSet(_ lift: Lift) -> String {
        let sets = working(lift.sets)
        guard let exercise = Catalog.exercise(lift.exerciseID) else {
            return top(sets, assisted: false).map(PersonalBest.setText) ?? ""
        }
        guard let set = top(sets, assisted: exercise.tracking == .assistedReps) else { return "" }
        let effort = set.rpe.map { " @ \(decimalText($0))" } ?? ""
        return exercise.columns(of: sets).figure(of: set) + effort
    }

    private static func top(_ sets: [SetInput], assisted: Bool) -> SetInput? {
        let sign: Double = assisted ? -1 : 1
        return sets.max { lhs, rhs in
            let (left, right) = (sign * (lhs.loadLb ?? 0), sign * (rhs.loadLb ?? 0))
            if left != right { return left < right }
            return done(lhs) < done(rhs)
        }
    }

    /// How much one set did, by what it records: reps, else distance, else time.
    private static func done(_ set: SetInput) -> Double {
        set.reps.map(Double.init) ?? set.distanceM ?? set.durationS ?? 0
    }

    /// "1 set", "18 sets".
    private static func count(_ number: Int, _ noun: String) -> String {
        number == 1 ? "1 \(noun)" : "\(number) \(noun)s"
    }
}
