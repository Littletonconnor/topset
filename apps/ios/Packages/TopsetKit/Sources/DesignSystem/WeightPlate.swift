import CoreGraphics
import Foundation

/// A plate from the lifter's gym: the size and colour a plate of that weight
/// has. Pounds and kilograms each have their own set, because a 25 is a big
/// red plate in one and a small green one in the other.
public nonisolated struct WeightPlate: Equatable, Sendable {
    /// Its weight in the lifter's unit, as stamped on it.
    let weight: Double
    let metric: Bool

    public init(_ weight: Double, metric: Bool) {
        self.weight = weight
        self.metric = metric
    }

    /// The sizes there is a picture of, largest first.
    static let sizes: [(radius: CGFloat, thickness: CGFloat, picture: String)] = [
        (225, 38, "plate-38"), (185, 34, "plate-185-34"), (150, 32, "plate-150-32"), (115, 24, "plate-115-24"),
        (95, 18, "plate-95-18"), (78, 14, "plate-78-14"),
    ]

    /// Which of `sizes` it is.
    var size: Int {
        let lightest: [Double] = metric ? [20, 15, 10, 5, 2.5] : [45, 35, 25, 10, 5]
        return lightest.firstIndex { weight >= $0 } ?? lightest.count
    }

    /// The colours lifters know: a pound gym's 45s are Topset's blue, and kilograms follow competition plates.
    public var color: PlateColor {
        if metric {
            switch weight {
            case 25...: return .red
            case 20..<25: return .blue
            case 15..<20: return .yellow
            case 10..<15: return .green
            case 2.5..<5: return .black
            default: return .white
            }
        }
        switch weight {
        case 45...: return .blue
        case 35..<45: return .yellow
        case 25..<35: return .green
        case 5..<10: return .black
        default: return .white
        }
    }

    /// As stamped on it.
    var letters: String { weight.formatted(.number.precision(.fractionLength(0...2))) }

    func onBar(gold: Bool) -> BarPlate {
        let size = Self.sizes[size]
        return BarPlate(
            picture: size.picture, radius: size.radius, thickness: size.thickness, color: color,
            letters: letters, gold: gold, isWeight: true)
    }

    /// The plates to draw: every one, or the heaviest that fit on the sleeve.
    static func fitting(_ plates: [WeightPlate]) -> [WeightPlate] {
        var room = BarLayout.room
        return plates.sorted { $0.weight > $1.weight }.prefix { plate in
            room -= sizes[plate.size].thickness
            return room >= 0
        }
    }
}
