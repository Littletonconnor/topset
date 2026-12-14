import Foundation
import Training

/// One cardio exercise of a finished workout, as Apple Health gets it: its
/// own workout of the matching type, from the first piece's start to the
/// last piece's end, with the distance covered. Health keeps one activity
/// type per workout, so cardio inside a lifting workout is written beside
/// it rather than inside it.
public struct CardioSession: Hashable, Sendable {
    public let kind: CardioKind
    /// Topset's workout id and the exercise's, so it is written once.
    public let externalID: String
    public let name: String
    public let start: Date
    public let end: Date
    /// Nil when no piece has a distance.
    public let metres: Double?

    /// The cardio sessions of a workout's exercises, in order. A piece runs
    /// from its tick back by its time (a minute when it has none), kept
    /// inside the workout.
    public static func of(_ workout: Workout) -> [CardioSession] {
        let workoutEnd = workout.endedAt ?? .now
        return workout.orderedExercises.compactMap { exercise in
            let tracking = Catalog.exercise(exercise.exerciseID)?.tracking ?? .weightReps
            guard let kind = CardioKind(exerciseID: exercise.exerciseID, tracking: tracking) else { return nil }
            let work = exercise.orderedSets.filter { $0.type != .warmup && $0.isLogged }
            let pieces = work.compactMap { set -> (Date, Date)? in
                guard let done = set.completedAt else { return nil }
                let end = min(done, workoutEnd)
                let start = max(workout.startedAt, end.addingTimeInterval(-(set.durationS ?? 60)))
                return (start, end)
            }
            guard let first = pieces.map(\.0).min(), let last = pieces.map(\.1).max(), last > first else {
                return nil
            }
            let metres = work.compactMap(\.distanceM).reduce(0, +)
            return CardioSession(
                kind: kind, externalID: "\(workout.id):\(exercise.id)", name: Catalog.name(exercise.exerciseID),
                start: first, end: last, metres: metres > 0 ? metres : nil)
        }
    }
}
