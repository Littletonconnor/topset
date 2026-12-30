import DesignSystem
import Store
import SwiftUI
import Training

/// The picture at the top of the lift you're on: the lifter out on the land
/// beside the weight on this set. That is the bar with its plates, the
/// dumbbell, the kettlebell, the ball, the stack with its pin in, or the
/// plates that weigh as much. A lift done with no weight gets a plate for
/// each set done, with its reps or time on it. It stays in place from set to
/// set, so when the weight changes the plates come off and go on. It folds
/// away while the keypad is open and at the largest text sizes, where the
/// numbers need the room.
struct LiftPicture: View {
    /// The set to load for: the one you're on, else the last one.
    let set: WorkoutSet?
    let gym: GymInput
    /// A set just beat the lift's best: the heaviest plate gets a gold band.
    let isBest: Bool

    static let height: CGFloat = 148

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let set, let exercise = set.exercise, !typeSize.isAccessibilitySize {
            LoadedLift(
                exerciseID: exercise.exerciseID, loadLb: set.loadLb, gym: gym, isBest: isBest,
                done: Self.done(exercise)
            )
            .equatable()
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .clipShape(.rect(cornerRadius: Radius.xl))
            .motionTransition(.fade)
            .accessibilityHidden(true)
        }
    }

    /// What each set done came to, without its weight: "10", "0:45", "40".
    static func done(_ exercise: WorkoutExercise) -> [String] {
        let columns = exercise.columns
        guard let measure = columns.columns.last else { return [] }
        return exercise.orderedSets.filter(\.isLogged).map { columns.text(measure, of: $0.input) }
    }
}

/// The picture itself, from plain values, so the plates are worked out again
/// only when the lift, its weight or its sets change, never on the screen's
/// other redraws.
struct LoadedLift: View, Equatable {
    let exerciseID: String
    let loadLb: Double?
    let gym: GymInput
    let isBest: Bool
    let done: [String]

    var body: some View {
        WeightScene(exerciseID, light: TrailLight(at: .now)) {
            LoadGear(Catalog.exercise(exerciseID), loadLb: loadLb, gym: gym, isBest: isBest, done: done)
        }
        // Another lift is another picture, not a change of weight.
        .id(exerciseID)
    }
}
