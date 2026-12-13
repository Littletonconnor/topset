import Foundation

/// Working loads moved during a workout, with what they were, so Undo can
/// put them back.
public struct LoadChange {
    /// "Last warm-up was RPE 3. Starting at 55."
    public let because: String
    let previous: [(set: WorkoutSet, loadLb: Double)]
}
