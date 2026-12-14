import Contracts
import Training

/// What a slot asks for when an exercise goes into it: reps and a load for a
/// lift, a range of seconds for a hold, a distance for a carry or a piece of
/// cardio, and the machine's help for an assisted lift.
public struct SlotStart: Hashable, Sendable {
    /// Nil for holds, carries and cardio, which aim for time or distance.
    public let reps: WireRange?
    public let target: LoadTarget

    /// `reps` is the slot's range before (a swap keeps it), `fallback` the
    /// range a lift starts with when the slot had none; `loadLb` comes from
    /// the lifter's history of the new exercise.
    public init(
        _ exercise: CatalogExercise, reps: WireRange?, fallback: WireRange, loadLb: Double?,
        unit: WeightUnit = .current
    ) {
        let tracking = exercise.tracking
        guard let measure = MeasureRange.starting(tracking: tracking, scale: exercise.scale, unit: unit) else {
            self.reps = reps ?? fallback
            target =
                switch tracking {
                case .assistedReps: loadLb.map { .assisted(assistLb: $0) } ?? .rpe
                default: loadLb.map { .load(lb: $0) } ?? .rpe
                }
            return
        }
        self.reps = nil
        let load = tracking == .weightTime || tracking == .weightDistance ? loadLb : nil
        if let distance = measure.distanceM {
            target = .distance(
                meters: distance.min, maxMeters: distance.max > distance.min ? distance.max : nil, loadLb: load)
        } else {
            let seconds = measure.seconds ?? Bounds(min: 30, max: 60)
            target = .time(seconds: Int(seconds.min), maxSeconds: Int(seconds.max), loadLb: load)
        }
    }
}
