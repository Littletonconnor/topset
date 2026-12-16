import Foundation

/// Working loads moved during a workout, with what they were, so Undo can
/// put them back.
public struct LoadChange {
    /// "That was RPE 10. Next set 90."
    public let because: String
    /// Where the working sets moved to, in pounds; the first lift's when several moved.
    public let loadLb: Double
    let previous: [(set: WorkoutSet, loadLb: Double)]
    /// How many lifts moved: one, unless a light day started several lighter.
    public let lifts: Int

    init(because: String, loadLb: Double, previous: [(set: WorkoutSet, loadLb: Double)], lifts: Int = 1) {
        self.because = because
        self.loadLb = loadLb
        self.previous = previous
        self.lifts = lifts
    }
}
