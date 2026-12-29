import SwiftUI

/// Where each plate stands: side by side in the middle of the page, all of them smaller when there are too many.
struct PlateRowShape {
    let places: [(x: CGFloat, radius: CGFloat)]

    static let height: CGFloat = tallest * 2 + Space.s2
    private static let tallest: CGFloat = 58
    /// Half the width of each of `WeightPlate.sizes`.
    private static let radii: [CGFloat] = [tallest, 48, 39, 26, 16, 11]
    private static let gap: CGFloat = 4
    private static let margin: CGFloat = 10

    init(width: CGFloat, plates: [WeightPlate]) {
        let radii = plates.map { Self.radii[$0.size] }
        let gaps = Self.gap * CGFloat(max(radii.count - 1, 0))
        let whole = radii.reduce(0) { $0 + $1 * 2 }
        let share = whole > 0 ? min(1, max(width - Self.margin * 2 - gaps, 0) / whole) : 1
        var left = (width - whole * share - gaps) / 2
        places = radii.map { radius in
            defer { left += radius * share * 2 + Self.gap }
            return (left + radius * share, radius * share)
        }
    }
}
