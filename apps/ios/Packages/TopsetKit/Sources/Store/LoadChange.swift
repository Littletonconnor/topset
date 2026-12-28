import Foundation

/// Working sets moved during a workout, by load or by reps, with what they
/// were, so Undo can put them back.
public struct LoadChange {
    /// "That was RPE 10. Next set 90."
    public let because: String
    /// Where the working sets moved to, in pounds; the first lift's when several moved.
    public let loadLb: Double
    /// Fewer reps to aim for at the same load, or nil when the load moved.
    public let reps: Int?
    let previous: [(set: WorkoutSet, loadLb: Double)]
    let previousReps: [(set: WorkoutSet, reps: Int)]
    /// How many lifts moved: one, unless a light day started several lighter.
    public let lifts: Int

    /// Another load, and on a big step up fewer reps with it.
    init(
        because: String, loadLb: Double, previous: [(set: WorkoutSet, loadLb: Double)], lifts: Int = 1,
        previousReps: [(set: WorkoutSet, reps: Int)] = []
    ) {
        self.because = because
        self.loadLb = loadLb
        self.previous = previous
        self.lifts = lifts
        self.previousReps = previousReps
        reps = nil
    }

    /// The same load for fewer reps.
    init(because: String, loadLb: Double, reps: Int, previousReps: [(set: WorkoutSet, reps: Int)]) {
        self.because = because
        self.loadLb = loadLb
        self.reps = reps
        self.previousReps = previousReps
        previous = []
        lifts = 1
    }
}
