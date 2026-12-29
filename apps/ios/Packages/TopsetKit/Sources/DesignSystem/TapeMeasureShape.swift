import SwiftUI

/// Where everything on a tape measure goes: the reading under the pointer, and the tape running off the page.
struct TapeMeasureShape {
    let size: CGSize
    let reading: TapeMeasure.Reading

    struct Tick: Equatable {
        let x: CGFloat
        /// On a whole inch or centimetre with room for its number.
        let value: Int?
        /// How far down the tape it goes.
        let length: CGFloat
    }

    static let height: CGFloat = drum + 12
    /// The drum the tape winds on, across.
    static let drum: CGFloat = 156
    /// The tape's own height.
    static let ribbon: CGFloat = 46
    /// How wide a number is with the room round it.
    private static let number: CGFloat = 44

    /// The tape's top edge.
    var top: CGFloat { size.height - Self.ribbon }
    /// The middle of the case, which runs a little off the page.
    var middle: CGPoint { CGPoint(x: size.width - 60, y: size.height - Self.drum / 2 + 4) }
    /// Where the tape comes out of the case.
    var mouth: CGFloat { middle.x - Self.drum / 2 - 4 }
    /// Where the reading is.
    var pointer: CGFloat { mouth * 0.58 }

    /// The points one inch or centimetre takes: fewer for a big change, so both ends of it show.
    var scale: CGFloat {
        let moved = abs((reading.from ?? reading.now) - reading.now)
        return min(reading.parts == 8 ? 76 : 34, (mouth - pointer - 8) / max(moved, 0.001))
    }

    func across(_ value: Double) -> CGFloat { pointer + (value - reading.now) * scale }

    var ticks: [Tick] {
        let parts = scale / CGFloat(reading.parts) >= 4 ? reading.parts : 1
        let every = max(1, Int((Self.number / scale).rounded(.up)))
        let first = max(0, Int(((reading.now - pointer / scale) * Double(parts)).rounded(.down)))
        let last = max(first, Int(((reading.now + (mouth - pointer) / scale) * Double(parts)).rounded(.up)))
        return (first...last).map { place in
            let isWhole = place % parts == 0
            let value = place / parts
            let isHalf = parts.isMultiple(of: 2) && place % parts == parts / 2
            return Tick(
                x: across(Double(place) / Double(parts)), value: isWhole && value % every == 0 ? value : nil,
                length: isWhole ? 22 : isHalf ? 16 : 9)
        }
    }
}
