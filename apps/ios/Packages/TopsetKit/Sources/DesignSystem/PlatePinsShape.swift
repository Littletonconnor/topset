import SwiftUI

/// Where the pins and their plates go.
struct PlatePinsShape: Equatable {
    let height: CGFloat
    /// The room one pin has, for its plates, its name and a tap.
    let column: CGFloat
    /// The middle of each pin.
    private let middles: [CGFloat]
    private let step: CGFloat
    private let most: Int
    private let widest: CGFloat

    static let margin: CGFloat = 14
    /// The room between two groups.
    static let gap: CGFloat = 14
    /// A plate no thicker than this, on a pin with room for a few.
    private static let thickest: CGFloat = 26
    private static let tallest: CGFloat = 136
    /// Pins stand at least this many plates tall.
    static let fewest = 3
    /// The pin over a full stack.
    private static let tip: CGFloat = 14
    private static let foot: CGFloat = 4

    init(width: CGFloat, height: CGFloat, pins: [PlatePins.Pin], room: Int = fewest) {
        self.height = height
        let gaps = pins.dropFirst().count { $0.startsGroup }
        let across = width - Self.margin * 2 - Self.gap * CGFloat(gaps)
        let column = max(across, 0) / CGFloat(max(pins.count, 1))
        self.column = column
        most = Self.most(pins, room)
        step = Self.step(most)
        let cap: CGFloat =
            switch pins.count {
            case ...2: 112
            case 3: 84
            case 4: 70
            default: 54
            }
        widest = min(column * 0.86, cap)
        var left = Self.margin
        middles = pins.enumerated().map { index, pin in
            if index > 0, pin.startsGroup { left += Self.gap }
            defer { left += column }
            return left + column / 2
        }
    }

    private static func most(_ pins: [PlatePins.Pin], _ room: Int) -> Int {
        max(pins.map(\.plates.count).max() ?? 0, room)
    }

    private static func step(_ most: Int) -> CGFloat { min(thickest, tallest / CGFloat(most)) }

    /// How tall the pins stand: as the fullest one needs, with room for this many plates.
    static func height(_ pins: [PlatePins.Pin], room: Int = fewest) -> CGFloat {
        let most = most(pins, room)
        return step(most) * CGFloat(most) + foot + tip + Space.s2
    }

    func across(_ index: Int) -> CGFloat { middles.indices.contains(index) ? middles[index] : 0 }

    func post(_ index: Int) -> CGRect {
        let top = height - Self.foot - step * CGFloat(most) - Self.tip
        return CGRect(x: across(index) - 2.5, y: top, width: 5, height: height - top)
    }

    func base(_ index: Int) -> CGRect {
        let wide = min(widest * 0.74, 40)
        return CGRect(x: across(index) - wide / 2, y: height - 3, width: wide, height: 5)
    }

    /// A plate counted from the ground.
    func plate(_ index: Int, _ place: Int, isEasy: Bool = false) -> CGRect {
        let wide = widest * (isEasy ? 0.7 : 1)
        return CGRect(
            x: across(index) - wide / 2, y: height - Self.foot - step * CGFloat(place + 1) + 0.7, width: wide,
            height: max(step - 1.4, 1))
    }
}
