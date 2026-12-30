/// Warm-up sets before a lift's first working set: how many, how heavy, how
/// many reps. The tier follows the working reps and load, the lift's kit and
/// whether its main muscles already worked this session. Ported from
/// packages/training/src/warmups.ts; both run fixtures/warmups.json.
public enum WarmUps {
    public struct Input: Sendable {
        /// The first working set's load and reps.
        public var workingLb: Double
        public var reps: Int
        public var loadingType: LoadingType
        public var tracking: Tracking
        public var mechanic: Mechanic
        /// A deadlift pulled from the floor: no bar set, nothing under plate height (135 lb, 60 kg).
        public var fromFloor: Bool
        /// Every main muscle of the lift already did a working set this session.
        public var warm: Bool
        /// The lift is still finding its weight: always at least one feeler set before the work.
        public var calibrating: Bool

        public init(
            workingLb: Double, reps: Int, loadingType: LoadingType, tracking: Tracking, mechanic: Mechanic,
            fromFloor: Bool, warm: Bool, calibrating: Bool
        ) {
            self.workingLb = workingLb
            self.reps = reps
            self.loadingType = loadingType
            self.tracking = tracking
            self.mechanic = mechanic
            self.fromFloor = fromFloor
            self.warm = warm
            self.calibrating = calibrating
        }
    }

    public struct Set: Codable, Equatable, Sendable {
        public let loadLb: Double
        public let reps: Int

        public init(loadLb: Double, reps: Int) {
            self.loadLb = loadLb
            self.reps = reps
        }
    }

    /// A share of the working load and the reps done at it.
    private typealias Step = (share: Double, reps: Int)

    public static let maxSets = 5
    /// The heavy tier starts this far over the bar (315 lb on a 45 lb bar).
    public static let heavyOverBarLb = 270.0
    /// The heaviest plate that is full size: 45 lb, or 20 kg (44.1 lb).
    private static let fullPlateLb = 45.5
    private static let barReps = 10

    private static let feeler: [Step] = [(0.55, 8)]
    private static let warmStrength: [Step] = [(0.7, 3)]

    private static func build(_ kit: LoadingType) -> [Step] {
        kit == .dumbbell ? [(0.5, 8), (0.7, 4)] : [(0.5, 8), (0.75, 4)]
    }

    private static func strength(_ kit: LoadingType) -> [Step] {
        switch kit {
        case .barbell: [(0.4, 5), (0.6, 4), (0.8, 3)]
        case .dumbbell: [(0.3, 8), (0.5, 5), (0.7, 3)]
        default: [(0.3, 8), (0.5, 5), (0.7, 3), (0.85, 1)]
        }
    }

    /// Where a bar with full-size plates sits: the bar and two of the largest
    /// full plates (135 lb, or 60 kg).
    public static func plateHeightLb(_ gym: GymInput = .standard) -> Double {
        gym.barLb + 2 * (gym.platesLb.filter { $0 > 0 && $0 <= fullPlateLb }.max() ?? 0)
    }

    /// A floor pull lighter than plate height: the bar goes on blocks or
    /// stacked plates so it starts at mid-shin.
    public static func onBlocks(loadLb: Double, fromFloor: Bool, gym: GymInput = .standard) -> Bool {
        fromFloor && loadLb < plateHeightLb(gym) - 1e-6
    }

    /// True for a deadlift pulled from the floor, from the catalog's fields.
    public static func startsFromFloor(id: String, movementPattern: String, loadingType: LoadingType) -> Bool {
        guard loadingType == .barbell, movementPattern == "hinge", id.contains("deadlift") else { return false }
        return !["romanian", "stiff-leg", "landmine"].contains { id.contains($0) }
    }

    /// The gym's smallest load change for this kit.
    private static func increment(_ kit: LoadingType, gym: GymInput) -> Double {
        switch kit {
        case .barbell: gym.smallestPairLb
        case .dumbbell: gym.dumbbells.stepLb
        default: gym.machineStepLb
        }
    }

    private static func tooLight(_ input: Input, gym: GymInput, inc: Double) -> Bool {
        input.loadingType == .barbell ? input.workingLb <= gym.barLb : input.workingLb <= 2 * inc
    }

    private static func isHeavy(_ input: Input, gym: GymInput) -> Bool {
        input.reps <= 3 || (input.loadingType == .barbell && input.workingLb >= gym.barLb + heavyOverBarLb)
    }

    /// The tier's steps, or nil for no warm-up.
    private static func steps(_ input: Input, gym: GymInput) -> [Step]? {
        if input.mechanic == .isolation {
            return input.warm && !input.calibrating ? nil : feeler
        }
        let heavy = isHeavy(input, gym: gym)
        if input.warm {
            if input.reps >= 8 { return feeler }
            return heavy ? warmStrength + [(0.85, 1)] : warmStrength
        }
        if input.reps >= 8 { return build(input.loadingType) }
        let base = strength(input.loadingType)
        return heavy && input.loadingType == .barbell ? base + [(0.9, 1)] : base
    }

    /// The tier's sets before spacing: the bar set first, floor lifts from
    /// plate height unless the work is on blocks.
    private static func rawSets(_ input: Input, tier: [Step], gym: GymInput) -> [Set] {
        let kit = input.loadingType
        let height = plateHeightLb(gym)
        let floor = input.fromFloor && !onBlocks(loadLb: input.workingLb, fromFloor: true, gym: gym)
        // A warm-up for more than the bar is never less than the bar.
        let least = kit == .barbell ? gym.barLb : 0
        var sets = tier.map { step in
            Set(
                loadLb: max(
                    least, Loads.snap(input.workingLb * step.share, loadingType: kit, gym: gym, mode: .down)),
                reps: min(step.reps, input.reps + 2))
        }
        let strength = input.mechanic == .compound && !input.warm && input.reps <= 7
        if kit == .barbell, strength, !floor {
            sets.insert(Set(loadLb: gym.barLb, reps: barReps), at: 0)
        }
        guard floor else { return sets }
        return sets.map { $0.loadLb < height ? Set(loadLb: height, reps: 5) : $0 }
    }

    /// Sets far enough apart and far enough under the work to be worth doing.
    private static func spaced(_ sets: [Set], working: Double, inc: Double) -> [Set] {
        let top = working - max(inc, working * 0.05, 10)
        let gap = max(inc, 10)
        var kept: [Set] = []
        for set in sets {
            let apart = kept.last.map { set.loadLb >= $0.loadLb + gap } ?? true
            if set.loadLb > 0, set.loadLb <= top, apart { kept.append(set) }
        }
        return kept
    }

    /// Midpoints where a jump is too big, at most one per gap.
    private static func withMidpoints(_ sets: [Set], input: Input, gym: GymInput) -> [Set] {
        let limit = max(45, input.workingLb * 0.25)
        var out: [Set] = []
        for set in sets {
            if let prev = out.last, set.loadLb - prev.loadLb > limit {
                let mid = Loads.snap(
                    (prev.loadLb + set.loadLb) / 2, loadingType: input.loadingType, gym: gym, mode: .down)
                if mid > prev.loadLb, mid < set.loadLb { out.append(Set(loadLb: mid, reps: min(set.reps + 1, 5))) }
            }
            out.append(set)
        }
        return out
    }

    /// The warm-up sets for a lift, lightest first. Empty when it needs none.
    public static func sets(_ input: Input, gym: GymInput = WeightUnit.current.standardGym) -> [Set] {
        let kit = input.loadingType
        guard input.tracking == .weightReps, input.workingLb > 0,
            [.barbell, .dumbbell, .machine, .cable].contains(kit)
        else { return [] }
        let inc = increment(kit, gym: gym)
        guard let tier = steps(input, gym: gym), !tooLight(input, gym: gym, inc: inc) else { return [] }
        let kept = spaced(rawSets(input, tier: tier, gym: gym), working: input.workingLb, inc: inc)
        return Array(withMidpoints(kept, input: input, gym: gym).suffix(maxSets))
    }
}
