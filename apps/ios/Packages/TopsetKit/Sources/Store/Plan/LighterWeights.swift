import Contracts
import Foundation
import Training

/// The weights a lift's lighter sets land on, worked out from its heaviest
/// set, so back-offs and drops read as what goes on the bar. A share stays in
/// percent only while the lift has no weight yet.
public struct LighterWeights {
    let topLb: Double?
    let loadingType: LoadingType
    let gym: GymInput

    public init(topLb: Double?, exerciseID: String, gym: GymInput = WeightUnit.current.standardGym) {
        self.topLb = topLb.flatMap { $0 > 0 ? $0 : nil }
        let exercise = Catalog.exercise(exerciseID)
        loadingType = exercise?.loadingType ?? .machine
        self.gym = gym.forLift(exercise)
    }

    /// Whether there is a weight to work from.
    public var isKnown: Bool { topLb != nil }

    /// "225 lb", what back-offs `pct` percent under the top set come to; nil with no weight yet.
    public func backOff(_ pct: Int) -> String? {
        topLb.map { loadLabel(Loads.snap($0 * Double(100 - pct) / 100, loadingType: loadingType, gym: gym)) }
    }

    /// "160 → 125 lb", each drop `pct` percent under the set before and rounded down, as the workout plans them.
    public func drops(_ pct: Int, count: Int) -> String? {
        guard var load = topLb, count > 0 else { return nil }
        let loads = (0..<count).map { _ in
            load = Loads.snap(load * Double(100 - pct) / 100, loadingType: loadingType, gym: gym, mode: .down)
            return load
        }
        return (loads.dropLast().map { loadText($0) } + loads.suffix(1).map { loadLabel($0) }).joined(separator: " → ")
    }

    /// The shares worth offering: one for each weight the gym can make, keeping the one already picked.
    public static func offered(_ shares: [Int], keeping current: Int, text: (Int) -> String) -> [Int] {
        var seen: Set<String> = [text(current)]
        return Set(shares + [current]).sorted().filter { $0 == current || seen.insert(text($0)).inserted }
    }

    /// "10% lighter", for a lift with no weight yet.
    public static func share(_ pct: Int) -> String { String(localized: "\(pct)% lighter") }
}
