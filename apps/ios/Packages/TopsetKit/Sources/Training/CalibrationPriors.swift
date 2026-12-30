// Where a lift's first guess comes from when it has no history of its own: a
// related lift the lifter has logged, their bodyweight, or the lightest
// sensible load. Ported from packages/training/src/calibration/priors.ts and
// floor.ts.

/// e1RM of a lift ≈ ratio × e1RM of `from`. Spread is the ratio's own doubt.
public struct LiftRatio: Hashable, Sendable {
    public let from: String
    public let ratio: Double
    /// Used when the lifter's sex is female or not set.
    public let ratioFemale: Double?
    public let spread: Double

    /// The ratio to use for this lifter.
    public func value(sex: String?) -> Double {
        sex == "male" ? ratio : (ratioFemale ?? ratio)
    }
}

public enum CalibrationPriors {
    /// Crowd strength data shaded down, and one controlled study for the Smith
    /// machine. A lift across movement patterns gets a spread of at least
    /// 0.20, so the warm-ups, not the ratio, settle its load.
    public static let liftRatios: [String: LiftRatio] = [
        "barbell-bench-press": LiftRatio(from: "back-squat", ratio: 0.75, ratioFemale: 0.6, spread: 0.2),
        "deadlift": LiftRatio(from: "back-squat", ratio: 1.2, ratioFemale: 1.23, spread: 0.2),
        "front-squat": LiftRatio(from: "back-squat", ratio: 0.8, ratioFemale: 0.83, spread: 0.1),
        "smith-machine-squat": LiftRatio(from: "back-squat", ratio: 1, ratioFemale: nil, spread: 0.12),
        "incline-barbell-bench-press": LiftRatio(
            from: "barbell-bench-press", ratio: 0.85, ratioFemale: nil, spread: 0.1),
        "dumbbell-bench-press": LiftRatio(from: "barbell-bench-press", ratio: 0.38, ratioFemale: nil, spread: 0.15),
        "smith-machine-bench-press": LiftRatio(
            from: "barbell-bench-press", ratio: 0.88, ratioFemale: nil, spread: 0.08),
        "overhead-press": LiftRatio(from: "barbell-bench-press", ratio: 0.64, ratioFemale: nil, spread: 0.2),
        "barbell-row": LiftRatio(from: "barbell-bench-press", ratio: 0.85, ratioFemale: nil, spread: 0.2),
        "romanian-deadlift": LiftRatio(from: "deadlift", ratio: 0.7, ratioFemale: nil, spread: 0.15),
    ]

    /// e1RM ÷ bodyweight by experience: (male, female). Female is also used
    /// when sex is not set.
    static let bodyweight: [String: [Experience: (Double, Double)]] = [
        "back-squat": [.new: (0.75, 0.5), .intermediate: (1.25, 0.9), .advanced: (1.75, 1.3)],
        "barbell-bench-press": [.new: (0.6, 0.3), .intermediate: (1, 0.6), .advanced: (1.3, 0.85)],
        "deadlift": [.new: (1, 0.7), .intermediate: (1.5, 1.1), .advanced: (2, 1.6)],
        "overhead-press": [.new: (0.4, 0.2), .intermediate: (0.6, 0.4), .advanced: (0.8, 0.55)],
        "barbell-row": [.new: (0.5, 0.25), .intermediate: (0.85, 0.5), .advanced: (1.1, 0.7)],
    ]

    public static let bodyweightSpread = 0.3
    public static let bodyweightSpreadNoSex = 0.35
    public static let floorSpread = 0.4

    /// The bodyweight multiple for a lift, or nil when the table has none.
    public static func bodyweightRatio(id: String, experience: Experience, sex: String?) -> Double? {
        guard let pair = bodyweight[id]?[experience] else { return nil }
        return sex == "male" ? pair.0 : pair.1
    }

    /// The lifts whose first guess can come from this one.
    public static func liftsFrom(_ id: String) -> [String] {
        liftRatios.filter { $0.value.from == id }.map(\.key).sorted()
    }

    /// The first guess with nothing behind it: plate height for a floor pull
    /// (135 lb), the empty bar, the lightest dumbbell, one stack plate, or
    /// nothing added.
    public static func floor(
        id: String,
        loadingType: LoadingType,
        movementPattern: String,
        gym: GymInput = .standard
    ) -> Double {
        if loadingType == .barbell,
            WarmUps.startsFromFloor(id: id, movementPattern: movementPattern, loadingType: .barbell)
        {
            return WarmUps.plateHeightLb(gym)
        }
        return lightest(loadingType: loadingType, gym: gym)
    }

    /// The lightest load a working set can ask for: the empty bar (a floor
    /// pull goes on blocks), the lightest dumbbell, one stack plate, or
    /// nothing added.
    public static func lightest(loadingType: LoadingType, gym: GymInput = .standard) -> Double {
        switch loadingType {
        case .barbell: gym.barIs == .oneEnd ? gym.smallestPairLb : gym.barLb
        case .dumbbell: gym.dumbbells.minLb
        case .machine, .cable: gym.machineBaseLb.flatMap { $0 > 0 ? $0 : nil } ?? gym.machineStepLb
        case .bodyweight, .time: 0
        }
    }
}
