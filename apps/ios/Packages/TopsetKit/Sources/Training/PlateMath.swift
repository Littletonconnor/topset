/// The plates to put on each side of a barbell, for the weight stepper's hint:
/// "Each side of a 45 lb bar: 45 + 25".
public enum PlateMath {
    /// The fewest plates per side, largest first, or nil when this gym can't
    /// make the load exactly. An empty list means just the bar.
    public static func perSide(loadLb: Double, gym: GymInput = WeightUnit.current.standardGym) -> [Double]? {
        let quarter = gym.quarterLb
        let side = (loadLb - gym.barLb) / 2
        // Quarter units keep 1.25 lb and 1.25 kg plates exact.
        let target = Int(roundHalfUp(side / quarter))
        guard side >= 0, abs(Double(target) - side / quarter) < 1e-6 else { return nil }
        let plates = Set(gym.platesLb.map { Int(roundHalfUp($0 / quarter)) }.filter { $0 > 0 }).sorted(by: >)
        // fewest[q]: the smallest plate list that makes q quarter pounds.
        var fewest: [[Int]?] = Array(repeating: nil, count: target + 1)
        fewest[0] = []
        for amount in stride(from: 1, through: target, by: 1) {
            for plate in plates where plate <= amount {
                guard let rest = fewest[amount - plate] else { continue }
                if fewest[amount].map({ rest.count + 1 < $0.count }) ?? true {
                    fewest[amount] = ([plate] + rest).sorted(by: >)
                }
            }
        }
        return fewest[target].map { $0.map { Double($0) * quarter } }
    }

    /// The hint under the weight stepper, or nil when there is nothing useful to say.
    public static func hint(loadLb: Double, gym: GymInput = WeightUnit.current.standardGym, unit: WeightUnit = .current)
        -> String?
    {
        guard let plates = perSide(loadLb: loadLb, gym: gym) else { return nil }
        let bar = "\(loadLabel(gym.barLb, unit: unit)) bar"
        if plates.isEmpty { return "Just the \(bar)" }
        return "Each side of a \(bar): \(plates.map { loadText($0, unit: unit) }.joined(separator: " + "))"
    }
}
