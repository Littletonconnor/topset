import CoreGraphics

/// A block of training as land: each week a point on a ridge, higher the more
/// work it asks for, with a dip where an easy week is planned.
struct ClimbShape: Equatable {
    let size: CGSize
    /// How high each week is, from 0 to 1.
    let weeks: [Double]

    /// Room for the title over the land, and for the week numbers under it.
    private var top: CGFloat { size.height * 0.5 }
    private var bottom: CGFloat { size.height - 46 }

    /// Where a week is across the picture: week 1 is 0.
    func across(_ week: Double) -> CGFloat {
        guard weeks.count > 1 else { return size.width * (0.5 + CGFloat(week)) }
        let side = column / 2
        return side + CGFloat(week) * (size.width - 2 * side) / CGFloat(weeks.count - 1)
    }

    /// The width a week has for its number and a tap.
    var column: CGFloat { size.width / CGFloat(max(weeks.count, 1)) }

    /// The ridge between two weeks curves, level at each one, so every week reads as a place to stand.
    func height(_ week: Double) -> CGFloat {
        guard let first = weeks.first, let last = weeks.last else { return bottom }
        let share: Double
        if week <= 0 {
            share = max(0, first + week * 0.4)
        } else if week >= Double(weeks.count - 1) {
            // The last week is a summit: the land falls away past it.
            share = max(0, last - (week - Double(weeks.count - 1)) * 0.3)
        } else {
            let index = Int(week)
            let along = week - Double(index)
            let eased = along * along * (3 - 2 * along)
            share = weeks[index] + (weeks[index + 1] - weeks[index]) * eased
        }
        return bottom - CGFloat(share) * (bottom - top)
    }

    func point(_ week: Double) -> CGPoint { CGPoint(x: across(week), y: height(week)) }

    /// The ridge from one week to another, sampled finely enough to look curved.
    func ridge(from start: Double, to end: Double) -> [CGPoint] {
        guard end > start else { return [] }
        let steps = max(2, Int((end - start) * 14))
        return (0...steps).map { point(start + (end - start) * Double($0) / Double(steps)) }
    }

    /// Before week 1 and past the last, to the picture's edges.
    var ends: ClosedRange<Double> {
        guard weeks.count > 1 else { return -1...1 }
        let step = (size.width - column) / CGFloat(weeks.count - 1)
        let over = Double(column / 2 / step) + 0.05
        return -over...Double(weeks.count - 1) + over
    }

    /// Each week's height for a plan: training weeks climb as the work builds
    /// to the last one, and an easy week drops below them all.
    static func heights(weeks: Int, easy: Set<Int>) -> [Double] {
        let count = max(weeks, 1)
        let training = (1...count).filter { !easy.contains($0) }
        return (1...count).map { week in
            guard let place = training.firstIndex(of: week) else { return 0.08 }
            guard training.count > 1 else { return 0.6 }
            return 0.3 + 0.7 * Double(place) / Double(training.count - 1)
        }
    }
}
