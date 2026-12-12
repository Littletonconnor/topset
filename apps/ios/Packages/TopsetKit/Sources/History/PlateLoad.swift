import Foundation

/// How a weight goes on a 45 lb barbell: the plates on one side, heaviest
/// first, using 45, 35, 25, 10, 5 and 2.5. Loads round down to the nearest
/// 5 lb you can actually build; under the bar's weight, no plates.
struct PlateLoad: Hashable, Sendable {
    static let barLb: Double = 45
    static let plates: [Double] = [45, 35, 25, 10, 5, 2.5]

    /// The load the bar shows, a multiple of 5.
    let loadLb: Double
    /// One side, heaviest first.
    let perSide: [Double]

    init(_ target: Double) {
        let load = max(Self.barLb, (target / 5).rounded(.down) * 5)
        var side = (load - Self.barLb) / 2
        var plates: [Double] = []
        for plate in Self.plates {
            while side >= plate - 0.001 {
                plates.append(plate)
                side -= plate
            }
        }
        loadLb = load
        perSide = plates
    }

    /// "45 + 45 + 25 + 5 + 2.5 a side", or "Just the bar".
    var text: String {
        perSide.isEmpty ? "Just the bar" : perSide.map(plateText).joined(separator: " + ") + " a side"
    }

    /// Spoken: "two 45s, a 25, a 5 and a 2.5 a side".
    var spoken: String {
        guard !perSide.isEmpty else { return "Just the bar" }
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
            return "\(count) \(plateText(group.plate))\(group.count > 1 ? "s" : "")"
        }
        let list = parts.count > 1 ? parts.dropLast().joined(separator: ", ") + " and " + (parts.last ?? "") : parts[0]
        return list + " a side"
    }

    private func plateText(_ plate: Double) -> String {
        plate == plate.rounded() ? String(Int(plate)) : String(plate)
    }
}
