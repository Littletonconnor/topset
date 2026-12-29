/// How a lift's top set today compares with last time's, for the line that
/// opens the Workout complete screen: "Back Squat 225 × 5, 1 more rep than
/// last time." Only gains count: a lighter or equal day leads with nothing.
public struct VersusLastTime: Equatable, Sendable {
    public enum Gain: Equatable, Sendable {
        /// The top set was this much heavier.
        case heavier(byLb: Double)
        /// Same weight, this many more reps.
        case moreReps(Int)
    }

    public var name: String
    public var top: SetInput
    public var gain: Gain

    /// The gain of one lift, or nil when today's top set didn't beat last time's.
    /// On an assisted lift the weight is the machine's help, so more of it is
    /// no gain: only more reps at the same help count.
    public static func gain(
        name: String, today: [SetInput], last: [SetInput], assisted: Bool = false
    ) -> VersusLastTime? {
        guard let now = top(of: today), let before = top(of: last) else { return nil }
        let nowLoad = now.loadLb ?? 0
        let beforeLoad = before.loadLb ?? 0
        guard let nowReps = now.reps, let beforeReps = before.reps else { return nil }
        if !assisted, nowLoad > beforeLoad, strength(nowLoad, nowReps) >= strength(beforeLoad, beforeReps) {
            return VersusLastTime(name: name, top: now, gain: .heavier(byLb: nowLoad - beforeLoad))
        }
        if nowLoad == beforeLoad, nowReps > beforeReps {
            return VersusLastTime(name: name, top: now, gain: .moreReps(nowReps - beforeReps))
        }
        return nil
    }

    /// The set to beat today, from last time's sets: their top working set,
    /// "Beat 240 × 6", or "Beat 9 reps" on a bodyweight lift. Nil with none.
    public static func toBeat(_ last: [SetInput], unit: WeightUnit = .current) -> String? {
        guard let set = top(of: last), let reps = set.reps else { return nil }
        guard let load = set.loadLb, load > 0 else { return reps == 1 ? "Beat 1 rep" : "Beat \(reps) reps" }
        return "Beat \(loadText(load, unit: unit)) × \(reps)"
    }

    /// Whether today's weight can beat last time's top set: a lighter one, for more reps, isn't there to. No weight yet can.
    public static func isInReach(_ last: [SetInput], from loadLb: Double?) -> Bool {
        guard let loadLb, let best = top(of: last)?.loadLb else { return true }
        return loadLb >= best
    }

    /// The biggest gain across the workout's lifts: the most weight added
    /// for its size, a rep counting as about 3 % of the weight.
    public static func lead(_ gains: [VersusLastTime]) -> VersusLastTime? {
        gains.max { $0.size < $1.size }
    }

    /// "Back Squat 225 × 5, 1 more rep than last time."
    public var text: String {
        let set =
            top.loadLb.flatMap { $0 > 0 ? "\(loadText($0)) × \(top.reps ?? 0)" : nil }
            ?? (top.reps == 1 ? "1 rep" : "\(top.reps ?? 0) reps")
        switch gain {
        case .heavier(let byLb): return "\(name) \(set), \(loadLabel(byLb)) more than last time."
        case .moreReps(let reps):
            return "\(name) \(set), \(reps == 1 ? "1 more rep" : "\(reps) more reps") than last time."
        }
    }

    /// A heavier set counts only if it was as strong a set (Epley): 245 × 1
    /// after 225 × 8 is heavier but not better.
    private static func strength(_ load: Double, _ reps: Int) -> Double {
        load * (1 + Double(reps) / 30)
    }

    private var size: Double {
        switch gain {
        case .heavier(let byLb): byLb / max(top.loadLb ?? 1, 1)
        case .moreReps(let reps): Double(reps) * 0.03
        }
    }

    /// The heaviest working set, the most reps breaking a tie.
    static func top(of sets: [SetInput]) -> SetInput? {
        sets.filter { $0.type != .warmup && $0.reps != nil }
            .max { ($0.loadLb ?? 0, $0.reps ?? 0) < ($1.loadLb ?? 0, $1.reps ?? 0) }
    }
}
