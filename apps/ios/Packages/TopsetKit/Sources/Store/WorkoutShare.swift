import Foundation
import Training

/// A finished workout as something to share: its length and sets, then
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
    public static func moment(of workout: Workout, bests: Set<String>) -> SharedWorkout {
        let figures = WorkoutQuery.figures(of: workout)
        let lifts = workout.orderedExercises.map { exercise in
            Lift(
                exerciseID: exercise.exerciseID, name: exercise.name,
                sets: exercise.orderedSets.filter(\.isLogged).counted, isBest: bests.contains(exercise.exerciseID))
        }
        var moment = moment(
            name: workout.name, seconds: figures.durationSeconds, lifts: lifts)
        moment.workoutID = workout.id
        return moment
    }

    /// "Back Squat 255 × 6 @ 8": a workout's first lift with a working set, and its top set.
    public static func lead(_ workout: Workout) -> String? {
        for exercise in workout.orderedExercises {
            let sets = exercise.orderedSets.filter(\.isLogged).counted
            let set = topSet(Lift(exerciseID: exercise.exerciseID, name: exercise.name, sets: sets))
            if !set.isEmpty { return "\(exercise.name) \(set)" }
        }
        return nil
    }

    /// - Parameter seconds: the workout's length; 0 for an imported one that has none.
    static func moment(name: String, seconds: Int, lifts: [Lift]) -> SharedWorkout {
        let trained = merged(lifts).filter { !working($0.sets).isEmpty }
        let lines = trained.map { lift in
            SharedWorkout.Line(
                exerciseID: lift.exerciseID, name: lift.name, figure: figure(lift),
                figureWithoutWeights: count(working(lift.sets).count, "set"),
                isBest: lift.isBest, sets: working(lift.sets).count)
        }
        let time = seconds > 0 ? minutes(seconds) : nil
        let sets = count(trained.reduce(0) { $0 + working($1.sets).count }, "set")
        let newBests = lines.count(where: \.isBest)
        let done = [sets, newBests == 0 ? nil : count(newBests, "PR")].compactMap { $0 }
        let detail = ((time.map { [$0] } ?? []) + done).joined(separator: " · ")
        return SharedWorkout(
            name: name, detail: detail, lines: lines, tally: done.joined(separator: ", "))
    }

    /// "52 min", and never 0.
    public static func minutes(_ seconds: Int) -> String {
        "\(max(1, Int((Double(seconds) / 60).rounded()))) min"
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
        guard let (set, columns) = top(lift) else { return "" }
        return columns.figure(of: set) + (set.rpe.map(EffortScale.current.after) ?? "")
    }

    /// The same set for the picture: the unit named and the effort left out, "245 lb × 6".
    private static func figure(_ lift: Lift) -> String {
        guard let (set, columns) = top(lift) else { return "" }
        return columns.figure(of: set, namesUnit: true)
    }

    /// A lift's top set and how its sets are written; one the catalog lacks reads as weight and reps.
    private static func top(_ lift: Lift) -> (SetInput, SetColumns)? {
        top(lift.exerciseID, working(lift.sets))
    }

    /// "230 × 6", "0:45" or "500 m in 1:58" for a lift's best working set; nil with none.
    static func top(_ exerciseID: String, of sets: [SetInput]) -> String? {
        top(exerciseID, sets).map { $1.figure(of: $0) }
    }

    private static func top(_ exerciseID: String, _ sets: [SetInput]) -> (SetInput, SetColumns)? {
        let exercise = Catalog.exercise(exerciseID)
        let columns = exercise?.columns(of: sets) ?? SetColumns(tracking: .weightReps, loadMode: .weight)
        return top(sets, assisted: exercise?.tracking == .assistedReps).map { ($0, columns) }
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
