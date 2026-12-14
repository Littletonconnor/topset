/// What a hold, carry or piece of cardio aims for: a range of seconds, a
/// range of metres, or both. Nil fields aren't part of the plan.
public struct MeasureRange: Codable, Hashable, Sendable {
    public var seconds: Bounds?
    public var distanceM: Bounds?

    public init(seconds: Bounds? = nil, distanceM: Bounds? = nil) {
        self.seconds = seconds
        self.distanceM = distanceM
    }

    /// The plan an unplanned exercise starts from: holds 0:30–1:00; carries
    /// 40–60 yd (or m); a piece of cardio 500 m on a rower, a mile (or km) on
    /// a treadmill or bike, 40 yd (or m) for a sprint. Nil for rep-based types.
    public static func starting(tracking: Tracking, scale: DistanceUnit, unit: WeightUnit = .current) -> Self? {
        let distance = { (low: Double, high: Double) in
            Bounds(min: scale.metres(fromValue: low, unit: unit), max: scale.metres(fromValue: high, unit: unit))
        }
        switch tracking {
        case .time, .weightTime:
            return MeasureRange(seconds: Bounds(min: 30, max: 60))
        case .weightDistance:
            return MeasureRange(distanceM: distance(40, 60))
        case .distanceTime:
            let piece: Double =
                switch scale {
                case .metres: 500
                case .long: 1
                case .short: 40
                }
            return MeasureRange(distanceM: distance(piece, piece))
        case .weightReps, .reps, .assistedReps:
            return nil
        }
    }

    /// From a next target's ranges; nil when it has neither.
    public init?(_ result: NextTargetResult) {
        guard result.seconds != nil || result.distanceM != nil else { return nil }
        self.init(seconds: result.seconds, distanceM: result.distanceM)
    }

    /// The prescription's target: a distance when the plan has one (with any
    /// time as its goal), else a time; nil when it has neither.
    public func target(loadLb: Double?) -> Target? {
        if let distanceM {
            return .distance(
                meters: distanceM.min, maxMeters: distanceM.max, loadLb: loadLb,
                seconds: seconds.map { Int(roundHalfUp($0.min)) })
        }
        guard let seconds else { return nil }
        return .time(seconds: Int(roundHalfUp(seconds.min)), maxSeconds: Int(roundHalfUp(seconds.max)), loadLb: loadLb)
    }

    /// The other way round: the ranges a time or distance target names.
    public init?(_ target: Target) {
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

    /// The value a planned set is filled with: the bottom of each range.
    public var startSeconds: Double? { seconds?.min }
    public var startMetres: Double? { distanceM?.min }
}
