import Foundation
import Training

extension WorkoutLog {
    /// A weight typed on a set goes to the sets after it that were to be
    /// lifted at the same weight: the plates are on the bar, so three sets at
    /// 210 changed to 215 is one number typed, not three. Sets with no weight
    /// yet take it too. A set planned or typed at another weight (a back-off,
    /// a ramp), one of another kind and one already logged keep theirs, and a
    /// weight that looks mistyped goes nowhere.
    /// - Parameter old: the set's weight before it was typed over.
    public func carry(_ loadLb: Double, from old: Double?, after set: WorkoutSet) {
        guard let exercise = set.exercise, let workout = exercise.workout, !looksMistyped(set) else { return }
        let later = exercise.orderedSets.drop { $0.id != set.id }.dropFirst()
        let moving = later.filter {
            !$0.isLogged && $0.type == set.type && $0.loadLb != loadLb && ($0.loadLb == nil || $0.loadLb == old)
        }
        guard !moving.isEmpty else { return }
        for next in moving {
            next.loadLb = loadLb
            next.updatedAt = .now
        }
        commit(workout)
    }
}
