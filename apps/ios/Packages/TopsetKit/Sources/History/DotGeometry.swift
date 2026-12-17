import CoreGraphics
import Foundation
import Training

/// Where each row's dot sits, in the lifter's unit: the shared scale, its
/// labels, and the line's x at every row, with light and off rows taking the
/// midpoint of their neighbours so the line runs through them.
nonisolated struct DotGeometry: Hashable, Sendable {
    let low: Double
    let high: Double
    let ticks: [Double]
    /// 0 to 1 across the track, per row.
    let positions: [Double]

    init(rows: [LiftLog.Row], scale: ClosedRange<Double>) {
        let unit = WeightUnit.current
        let bottom = unit.fromPounds(scale.lowerBound)
        let top = unit.fromPounds(scale.upperBound)
        low = bottom
        high = top
        ticks = LiftLog.ticks(bottom...top)
        let span = max(top - bottom, 1)
        let raw: [Double?] = rows.map { row in row.e1rmLb.map { (unit.fromPounds($0) - bottom) / span } }
        positions = raw.indices.map { index in
            if let value = raw[index] { return value }
            let before = raw[..<index].last { $0 != nil } ?? nil
            let after = raw[(index + 1)...].first { $0 != nil } ?? nil
            switch (before, after) {
            case (let left?, let right?): return (left + right) / 2
            case (let left?, nil): return left
            case (nil, let right?): return right
            default: return 0.5
            }
        }
    }

    func x(display value: Double, width: CGFloat) -> CGFloat {
        Self.inset + (width - 2 * Self.inset) * (value - low) / max(high - low, 1)
    }

    func x(at index: Int, width: CGFloat) -> CGFloat {
        Self.inset + (width - 2 * Self.inset) * positions[index]
    }

    static let inset: CGFloat = 8
}
