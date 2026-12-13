import Foundation
import Training

/// An estimated max as a real barbell load: the heaviest weight at or under
/// it that the lifter's gym can build, and the plates on one side. The
/// caption spells out the sum, so the picture always adds up to its number.
struct PlateLoad: Hashable, Sendable {
    let barLb: Double
    /// What the drawn bar weighs: bar plus both sides.
    let loadLb: Double
    /// One side, heaviest first.
    let perSide: [Double]

    init(_ target: Double, gym: GymInput = WeightUnit.current.standardGym) {
        let load = Loads.snap(target, loadingType: .barbell, gym: gym, mode: .down)
        barLb = gym.barLb
        loadLb = load
        perSide = PlateMath.perSide(loadLb: load, gym: gym) ?? []
    }

    /// Whether `e1rm` can be drawn on this gym's bar at all.
    static func fits(_ e1rm: Double, gym: GymInput = WeightUnit.current.standardGym) -> Bool { e1rm >= gym.barLb }

    /// "45 lb bar + 2.5 a side = 50 lb", or "Just the 45 lb bar".
    var text: String {
        let bar = "\(loadLabel(barLb)) bar"
        guard !perSide.isEmpty else { return "Just the \(bar)" }
        return "\(bar) + \(perSide.map { loadText($0) }.joined(separator: " + ")) a side = \(loadLabel(loadLb))"
    }

    /// Spoken: "two 45s, a 25, a 5 and a 2.5 a side on a 45 lb bar, 290 lb".
    var spoken: String {
        let bar = "\(loadLabel(barLb)) bar"
        guard !perSide.isEmpty else { return "Just the \(bar)" }
        var groups: [(plate: Double, count: Int)] = []
        for plate in perSide {
            if let last = groups.last, last.plate == plate {
                groups[groups.count - 1].count += 1
            } else {
                groups.append((plate, 1))
            }
        }
        let words = ["", "a", "two", "three", "four", "five", "six", "seven", "eight"]
        let parts = groups.map { group in
            let count = group.count < words.count ? words[group.count] : String(group.count)
            return "\(count) \(loadText(group.plate))\(group.count > 1 ? "s" : "")"
        }
        let list = parts.count > 1 ? parts.dropLast().joined(separator: ", ") + " and " + (parts.last ?? "") : parts[0]
        return "\(list) a side on a \(bar), \(loadLabel(loadLb))"
    }
}
