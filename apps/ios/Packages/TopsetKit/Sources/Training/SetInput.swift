// Input shapes for the training math, ported from packages/training/src/types.ts.
// Field names match packages/schema, so the shared JSON fixtures decode as is.
// All weights are pounds. All dates are local "YYYY-MM-DD" strings.

/// What kind of set it was. Warm-ups never count toward progression or bests.
/// A mini (rest-pause, myo-reps) or a drop is more reps in the same set, after
/// a short pause or at a lighter weight: it belongs to the set before it.
public enum SetType: String, Codable, Sendable, CaseIterable {
    case warmup
    case working
    case drop
    case failure
    case mini

    /// A mini or a drop: part of the working set before it.
    public var isPart: Bool { self == .mini || self == .drop }

    /// A working or failure set: the sets a prescription counts.
    public var isWork: Bool { self == .working || self == .failure }
}

/// What a set records, from the catalog's `tracking` field.
public enum Tracking: String, Codable, Sendable {
    case weightReps = "weight_reps"
    case reps
    case assistedReps = "assisted_reps"
    case time
    case weightTime = "weight_time"
    case weightDistance = "weight_distance"
    case distanceTime = "distance_time"
}

/// How load is added, from the catalog's `loading_type` field.
public enum LoadingType: String, Codable, Sendable {
    case barbell
    case dumbbell
    case machine
    case cable
    case bodyweight
    case time
}

/// Which side a row logged, when left and right are logged as separate sets.
public enum Side: String, Codable, Sendable {
    case left
    case right
}

/// The parts of a logged set the math reads.
public struct SetInput: Codable, Hashable, Sendable {
    public var type: SetType
    /// External load. Added load for BW+ sets; assistance for assisted sets.
    public var loadLb: Double?
    /// Per side when unilateral.
    public var reps: Int?
    public var rpe: Double?
    /// Set when left and right are logged as separate rows.
    public var side: Side?
    public var durationS: Double?
    /// Metres, for carries and cardio.
    public var distanceM: Double?

    public init(
        type: SetType,
        loadLb: Double?,
        reps: Int?,
        rpe: Double?,
        side: Side? = nil,
        durationS: Double? = nil,
        distanceM: Double? = nil
    ) {
        self.type = type
        self.loadLb = loadLb
        self.reps = reps
        self.rpe = rpe
        self.side = side
        self.durationS = durationS
        self.distanceM = distanceM
    }
}

/// An inclusive range, such as reps 6–8 or RPE 7–8.
public struct Bounds: Codable, Hashable, Sendable {
    public var min: Double
    public var max: Double

    public init(min: Double, max: Double) {
        self.min = min
        self.max = max
    }
}

/// Gym equipment, as on the Gym entity.
public struct GymInput: Codable, Hashable, Sendable {
    public struct Dumbbells: Codable, Hashable, Sendable {
        public var minLb: Double
        public var maxLb: Double
        public var stepLb: Double

        public init(minLb: Double, maxLb: Double, stepLb: Double) {
            self.minLb = minLb
            self.maxLb = maxLb
            self.stepLb = stepLb
        }
    }

    public var barLb: Double
    /// Plate sizes owned in pairs. Each size is assumed available as often as needed.
    public var platesLb: [Double]
    public var dumbbells: Dumbbells
    public var machineStepLb: Double

    /// A bar other than the gym's own straight one.
    public enum OtherBar: String, Codable, Hashable, Sendable {
        /// What this kind of bar mostly weighs, so a lighter load stands.
        case usual
        /// A landmine: plates on one end and the bar not counted.
        case oneEnd = "one_end"
    }

    /// Set by `forLift`. Nil is the gym's own bar, which no load goes under.
    public var barIs: OtherBar?
    /// Set by `forLift`. Where a stack's steps start, when not at 0: 10, 25, 40 is 15 lb steps from 10.
    public var machineBaseLb: Double?
    /// The stacks whose steps the lifter's sets have shown, by exercise id; `forLift` reads its lift's own.
    public var stacks: [String: WeightStack]?

    public init(barLb: Double, platesLb: [Double], dumbbells: Dumbbells, machineStepLb: Double) {
        self.barLb = barLb
        self.platesLb = platesLb
        self.dumbbells = dumbbells
        self.machineStepLb = machineStepLb
    }

    /// The grid this gym's equipment sits on, in pounds: a quarter pound for
    /// pound equipment, a quarter kilogram for kilogram equipment, so plate
    /// math stays in whole steps either way.
    public var quarterLb: Double {
        let values = [barLb, machineStepLb, dumbbells.stepLb] + platesLb
        let onPounds = values.allSatisfy { abs($0 * 4 - roundHalfUp($0 * 4)) < 1e-6 }
        return onPounds ? 0.25 : WeightUnit.kilograms.quarterInPounds
    }

    /// A commercial gym: 45 lb bar; plates 45, 35, 25, 10, 5, 2.5; dumbbells 5–100 by 5.
    public static let standard = GymInput(
        barLb: 45,
        platesLb: [45, 35, 25, 10, 5, 2.5],
        dumbbells: Dumbbells(minLb: 5, maxLb: 100, stepLb: 5),
        machineStepLb: 5
    )
}

/// Settings.steps_lb: the default "next weight up" per loading type.
public struct LoadSteps: Codable, Hashable, Sendable {
    public var barbell: Double
    public var dumbbell: Double
    public var machine: Double
    public var cable: Double

    public init(barbell: Double, dumbbell: Double, machine: Double, cable: Double) {
        self.barbell = barbell
        self.dumbbell = dumbbell
        self.machine = machine
        self.cable = cable
    }

    public static let standard = LoadSteps(barbell: 5, dumbbell: 5, machine: 5, cable: 5)
}

/// JavaScript's `Math.round`: halves go up, toward positive infinity. The
/// TypeScript math rounds this way, so the port must too.
func roundHalfUp(_ value: Double) -> Double {
    (value + 0.5).rounded(.down)
}

extension SetInput {
    /// Done for a time, with no reps and no distance counted.
    public var isTimed: Bool { durationS != nil && reps == nil && distanceM == nil }
}
