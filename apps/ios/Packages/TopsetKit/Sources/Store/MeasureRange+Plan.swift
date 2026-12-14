import Contracts
import Training

extension MeasureRange {
    /// The time and distance a program's target names; nil for targets in
    /// reps, load or effort.
    public init?(plan target: LoadTarget) {
        switch target {
        case .time(let seconds, let maxSeconds, _):
            self.init(seconds: Bounds(min: Double(seconds), max: Double(max(seconds, maxSeconds ?? seconds))))
        case .distance(let meters, let maxMeters, _, let seconds):
            self.init(
                seconds: seconds.map { Bounds(min: Double($0), max: Double($0)) },
                distanceM: Bounds(min: meters, max: max(meters, maxMeters ?? meters)))
        case .load, .percentOfE1RM, .rpe, .bodyweight, .assisted:
            return nil
        }
    }
}
