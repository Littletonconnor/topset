/// A lift whose working sets go at different weights in one workout, as 5/3/1
/// does, ported from packages/training/src/bySet.ts. The heaviest set stands
/// for the lift: progression judges it and moves it, and the other sets keep
/// their place under it.
public enum BySet {
    /// One working set: its reps, and its weight as a percent of the max or in pounds.
    public struct Dose: Codable, Hashable, Sendable {
        public var reps: Bounds
        public var pct: Double?
        public var loadLb: Double?

        public init(reps: Bounds, pct: Double? = nil, loadLb: Double? = nil) {
            self.reps = reps
            self.pct = pct
            self.loadLb = loadLb
        }

        var weight: Double { pct ?? loadLb ?? 0 }
    }

    /// The least a program can ask for, as the schema allows.
    static let leastPct = 40.0

    /// The set that asks for the most weight; the later one when two do.
    public static func heaviest(_ sets: [Dose]) -> Dose? {
        guard let first = sets.first else { return nil }
        return sets.reduce(first) { $1.weight >= $0.weight ? $1 : $0 }
    }

    /// The sets at another count: the lightest go first, and a set added repeats the last.
    public static func resized(_ sets: [Dose], to count: Int) -> [Dose] {
        var kept = sets
        while kept.count > max(count, 1), let least = kept.map(\.weight).min(),
            let index = kept.firstIndex(where: { $0.weight == least })
        {
            kept.remove(at: index)
        }
        guard let last = kept.last else { return kept }
        return kept + Array(repeating: last, count: max(count - kept.count, 0))
    }

    /// Every set moved by the same points of the max and the same reps, for a lighter week of a ramping program.
    public static func shifted(_ sets: [Dose], points: Double, moreReps: Double) -> [Dose] {
        sets.map { set in
            Dose(
                reps: Bounds(min: set.reps.min + moreReps, max: set.reps.max + moreReps),
                pct: set.pct.map { max(min(leastPct, $0), $0 + points) })
        }
    }

    /// What turns the sets into weights: the heaviest set's weight today, and what the gym can load.
    public struct Weights: Sendable {
        var topLb: Double
        var loadingType: LoadingType
        var gym: GymInput
        /// The max a percent is of, when today's weights come straight from it.
        var maxLb: Double?

        public init(topLb: Double, loadingType: LoadingType, gym: GymInput, maxLb: Double? = nil) {
            self.topLb = topLb
            self.loadingType = loadingType
            self.gym = gym
            self.maxLb = maxLb
        }
    }

    /// Each set's weight today. Percents come from the max, rounded down like any
    /// percent. Otherwise the heaviest set takes `topLb` and the others follow it:
    /// up by the same pounds, so all of them go up together, and down by the same
    /// share, so a much lighter day keeps the sets in proportion.
    public static func loads(_ sets: [Dose], at weights: Weights) -> [Double] {
        let planned = heaviest(sets)?.weight ?? 0
        let topLb = weights.topLb
        return sets.map { set in
            if let max = weights.maxLb, let pct = set.pct {
                return Loads.snap(max * pct / 100, loadingType: weights.loadingType, gym: weights.gym, mode: .down)
            }
            guard set.weight != planned else { return topLb }
            let isAhead = set.loadLb != nil && topLb >= planned
            let load = isAhead ? set.weight + topLb - planned : set.weight / planned * topLb
            return min(topLb, Loads.snap(load, loadingType: weights.loadingType, gym: weights.gym))
        }
    }
}
