import Foundation

/// Working loads moved during a workout, with what they were, so Undo can
/// put them back.
public struct LoadChange {
    /// "That was RPE 10. Next set 90."
    public let because: String
    let previous: [(set: WorkoutSet, loadLb: Double)]
}
