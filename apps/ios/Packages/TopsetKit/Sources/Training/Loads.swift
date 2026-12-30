import Synchronization

/// Snapping loads to what a gym can load, ported from packages/training/src/loads.ts.
public enum Loads {
    public enum SnapMode: String, Codable, Sendable {
        case nearest
        case down
        case up
    }

    private static let maxLb = 2000.0
    private static let barbellCache = Mutex<[String: [Double]]>([:])

    /// Every barbell total this gym can load: the bar plus matching plates on
    /// each side, any number of each plate. A landmine takes single plates on
    /// its one end. Under a bar whose weight is only the usual one, the
    /// smallest pair's steps go on down. Built once per plate set, then cached.
    public static func barbellLoads(_ gym: GymInput) -> [Double] {
        let quarterLb = gym.quarterLb
        let bar = "\(gym.barLb)|\(gym.barIs?.rawValue ?? "own")|\(quarterLb)"
        let key = "\(bar)|\(gym.platesLb.sorted().map { "\($0)" }.joined(separator: ","))"
        if let hit = barbellCache.withLock({ $0[key] }) { return hit }
        let ends = gym.barIs == .oneEnd ? 1 : 2
        // Quarter units per side, so 1.25 lb and 1.25 kg plates stay exact.
        let plates = gym.platesLb.map { Int(roundHalfUp($0 / quarterLb)) }.filter { $0 > 0 }
        let maxSide = Int((((maxLb - gym.barLb) / Double(ends)) / quarterLb).rounded(.down))
        guard maxSide >= 0 else { return [gym.barLb] }
        var reachable = [Bool](repeating: false, count: maxSide + 1)
        reachable[0] = true
        for side in stride(from: 1, through: maxSide, by: 1) {
            reachable[side] = plates.contains { $0 <= side && reachable[side - $0] }
        }
        // An empty landmine is no load.
        if gym.barIs == .oneEnd { reachable[0] = false }
        var loads = reachable.indices.filter { reachable[$0] }.map { gym.barLb + Double($0 * ends) * quarterLb }
        if gym.barIs == .usual { loads = lighterThanBar(gym) + loads }
        barbellCache.withLock { $0[key] = loads }
        return loads
    }

    /// The loads under a bar that may weigh less than usual, lightest first.
    private static func lighterThanBar(_ gym: GymInput) -> [Double] {
        let step = gym.smallestPairLb
        let count = max(0, Int((gym.barLb / step - 1e-6).rounded(.up)) - 1)
        return (0..<count).map { gym.barLb - Double(count - $0) * step }
    }

    /// Index of the first option at or above the target (binary search).
    private static func firstAtOrAbove(_ options: [Double], _ target: Double) -> Int {
        var low = 0
        var high = options.count
        while low < high {
            let mid = (low + high) / 2
            if options[mid] < target { low = mid + 1 } else { high = mid }
        }
        return low
    }

    private static func pick(_ options: [Double], _ target: Double, _ mode: SnapMode) -> Double {
        let low = firstAtOrAbove(options, target)
        let above = low < options.count ? options[low] : nil
        let below = low > 0 ? options[low - 1] : nil
        if above == target { return target }
        guard let above else { return below ?? target }
        guard let below else { return above }
        switch mode {
        case .down: return below
        case .up: return above
        // A tie goes down, the safer miss.
        case .nearest: return target - below <= above - target ? below : above
        }
    }

    /// Loads on a fixed grid from the lowest limit: min + n × step, kept within min and max.
    private static func stepped(
        _ target: Double,
        step: Double,
        within limits: ClosedRange<Double>,
        _ mode: SnapMode
    ) -> Double {
        let base = limits.lowerBound
        let stepsAbove = (target - base) / step
        let rounded: Double
        switch mode {
        case .down: rounded = (stepsAbove + 1e-9).rounded(.down)
        case .up: rounded = (stepsAbove - 1e-9).rounded(.up)
        case .nearest: rounded = roundHalfUp(stepsAbove - 1e-9)
        }
        return min(limits.upperBound, max(limits.lowerBound, base + rounded * step))
    }

    /// Snaps a load to something this gym can load. Barbell: bar plus plate
    /// pairs. Dumbbell: the rack's steps, per hand. Machine and cable: the stack
    /// step. Bodyweight: added load in the smallest plate.
    public static func snap(
        _ target: Double,
        loadingType: LoadingType,
        gym: GymInput = WeightUnit.current.standardGym,
        mode: SnapMode = .nearest
    ) -> Double {
        switch loadingType {
        case .barbell:
            return pick(barbellLoads(gym), gym.barIs == nil ? max(target, gym.barLb) : target, mode)
        case .dumbbell:
            let rack = gym.dumbbells
            return stepped(target, step: rack.stepLb, within: rack.minLb...rack.maxLb, mode)
        case .machine, .cable:
            return stepped(target, step: gym.machineStepLb, within: (gym.machineBaseLb ?? 0)...maxLb, mode)
        case .bodyweight:
            let smallest = min(gym.platesLb.filter { $0 > 0 }.min() ?? 5, 5)
            return stepped(target, step: smallest, within: 0...maxLb, mode)
        case .time:
            return target
        }
    }

    /// A drop that rounds down past this share, and past twice the share asked for, is a big kit step.
    static let maxRoundedDrop = 0.2

    /// The load `share` lighter, rounded down to the gym. Nil when that rounds
    /// to no change, or to a big step down (10 to 5 lb dumbbells: half the
    /// load for a 5% drop): the load holds there and reps do the work, so it
    /// never cycles between two dumbbells.
    public static func lighter(
        _ load: Double, by share: Double, loadingType: LoadingType, gym: GymInput = WeightUnit.current.standardGym
    ) -> Double? {
        let down = snap(load * (1 - share), loadingType: loadingType, gym: gym, mode: .down)
        // From the bar up, the bar is as light as it gets.
        let dropped = loadingType == .barbell && load >= gym.barLb ? max(down, gym.barLb) : down
        let limit = load * max(2 * share, maxRoundedDrop) + 1e-9
        return dropped < load && load - dropped <= limit ? dropped : nil
    }

    /// The next load up this gym can load, or nil at the top of the rack.
    public static func next(
        after load: Double, step: Double, loadingType: LoadingType, gym: GymInput = WeightUnit.current.standardGym
    ) -> Double? {
        let target = load + step
        var next = snap(target, loadingType: loadingType, gym: gym)
        if next <= load { next = snap(target, loadingType: loadingType, gym: gym, mode: .up) }
        return next > load ? next : nil
    }

    /// "Next weight up": the prescription's own step, else the setting for the loading type.
    public static func step(
        for loadingType: LoadingType,
        steps: LoadSteps = .standard,
        prescriptionStepLb: Double? = nil
    ) -> Double {
        if let prescriptionStepLb, prescriptionStepLb > 0 { return prescriptionStepLb }
        switch loadingType {
        case .barbell, .bodyweight: return steps.barbell
        case .dumbbell: return steps.dumbbell
        case .machine: return steps.machine
        case .cable: return steps.cable
        case .time: return 0
        }
    }
}
