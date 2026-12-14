/// What "better" means for a type measured in time or distance, which the
/// Exercise screen charts in place of an estimated 1RM: the longest hold, the
/// heaviest carry, the farthest piece of cardio. Lifts in reps, assisted
/// ones included, chart their 1RM.
public enum MeasureBest: Sendable {
    case longestHold
    case heaviestCarry
    case farthest

    public init?(_ tracking: Tracking) {
        switch tracking {
        case .time, .weightTime: self = .longestHold
        case .weightDistance: self = .heaviestCarry
        case .distanceTime: self = .farthest
        case .weightReps, .reps, .assistedReps: return nil
        }
    }

    /// "Longest hold", "Heaviest carry", "Farthest".
    public var title: String {
        switch self {
        case .longestHold: "Longest hold"
        case .heaviestCarry: "Heaviest carry"
        case .farthest: "Farthest"
        }
    }

    /// One session's best working set, in seconds, pounds or metres; nil
    /// when no working set has it.
    public func value(of sets: [SetInput], tracking: Tracking) -> Double? {
        let work = sets.filter { $0.type != .warmup }
        let values: [Double] =
            switch self {
            case .longestHold: work.compactMap { $0.seconds(for: tracking) }
            case .heaviestCarry: work.compactMap(\.loadLb)
            case .farthest: work.compactMap(\.distanceM)
            }
        return values.filter { $0 > 0 }.max()
    }

    /// "1:05", "70 lb", "2,000 m" or "1.5 mi".
    public func text(_ value: Double, scale: DistanceUnit, unit: WeightUnit = .current) -> String {
        switch self {
        case .longestHold: timeText(value)
        case .heaviestCarry: loadLabel(value, unit: unit)
        case .farthest: scale.text(value, unit: unit)
        }
    }

    /// "+0:15", "+10 lb", "+500 m", or nil when nothing moved. Seconds,
    /// pounds or metres in, in the shown unit out.
    public func changeText(_ change: Double, scale: DistanceUnit, unit: WeightUnit = .current) -> String? {
        let size = text(abs(change), scale: scale, unit: unit)
        guard change != 0, size != text(0, scale: scale, unit: unit) else { return nil }
        return "\(change > 0 ? "+" : "−")\(size)"
    }

    /// The fastest piece among working sets with both a distance and a time:
    /// a cardio session's best pace.
    public static func fastest(_ sets: [SetInput], scale: DistanceUnit) -> Piece? {
        sets.filter { $0.type != .warmup }
            .compactMap { set -> Piece? in
                guard let metres = set.distanceM, let seconds = set.durationS, metres > 0, seconds > 0 else {
                    return nil
                }
                return Piece(metres: metres, seconds: seconds, scale: scale)
            }
            .min { $0.seconds / $0.metres < $1.seconds / $1.metres }
    }
}
