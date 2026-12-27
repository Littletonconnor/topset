import CoreGraphics
import Foundation
import Store

/// Where a lift's dots go in the sky over its page: across by day and up by
/// weight, with the lifter on the ground under them. Plain values, so a dot is never
/// drawn over the lifter without a test saying so.
nonisolated struct SkyPlot: Equatable, Sendable {
    /// The sky from under the words down to the ground.
    let size: CGSize
    /// The whole width, wider than the dots so they keep clear of the screen's edges.
    let dates: ClosedRange<Date>
    /// The whole height, in `level`'s terms.
    let levels: ClosedRange<Double>
    /// The lifter's middle, across.
    let lifter: CGFloat

    /// The dots' height on a page.
    static let height: CGFloat = 206
    /// The lifter's square side.
    static let figure: CGFloat = 104
    /// Clear sky around the dots. The last one is well in, so its plate shows.
    static let leading: CGFloat = 26
    static let trailing: CGFloat = 66
    static let top: CGFloat = 36
    static let bottom: CGFloat = 76
    /// Under the lowest dot when it has to clear the lifter's head.
    static let overLifter: CGFloat = 122

    init(_ lift: LiftDots, size: CGSize) {
        self.size = size
        let day = 86_400.0
        let last = lift.dates?.upperBound ?? .now
        // One day alone stands on the right, where the latest always is.
        let first = min(lift.dates?.lowerBound ?? last, last.addingTimeInterval(-day))
        let across = Double(max(size.width - Self.leading - Self.trailing, 1))
        let perPoint = last.timeIntervalSince(first) / across
        let dates =
            first.addingTimeInterval(
                -perPoint * Double(Self.leading))...last.addingTimeInterval(
                perPoint * Double(Self.trailing))
        self.dates = dates
        let levels = lift.dots.map { Self.level(of: $0.value, lift.measure) }
        let highest = levels.max() ?? 1
        // One weight alone is as high as a weight goes.
        let lowest = levels.min().flatMap { $0 < highest ? $0 : nil } ?? highest - 1
        func scale(over bottom: CGFloat) -> ClosedRange<Double> {
            let perPoint = (highest - lowest) / Double(max(size.height - Self.top - bottom, 1))
            return (lowest - perPoint * Double(bottom))...(highest + perPoint * Double(Self.top))
        }
        let low = scale(over: Self.bottom)
        let right = size.width - 102
        // On the right under the latest, unless dots that low are in the way; then on the left, or under them all.
        let free = [right, 90].first { middle in
            lift.dots.allSatisfy { dot in
                abs(Self.across(dot.date, dates, size) - middle) > Self.figure / 2 + 8
                    || Self.down(Self.level(of: dot.value, lift.measure), low, size) < size.height - Self.figure - 12
            }
        }
        lifter = free ?? right
        self.levels = free == nil ? scale(over: Self.overLifter) : low
    }

    /// How high a value stands: better is always higher, so less help or a faster time rises too.
    static func level(of value: Double, _ measure: LiftMeasure) -> Double {
        measure.lessIsBetter ? -value : value
    }

    /// Where a dot is, from the plot's top leading corner.
    func point(_ dot: LiftDots.Dot, _ measure: LiftMeasure) -> CGPoint {
        CGPoint(
            x: Self.across(dot.date, dates, size), y: Self.down(Self.level(of: dot.value, measure), levels, size))
    }

    func across(_ date: Date) -> CGFloat { Self.across(date, dates, size) }

    private static func across(_ date: Date, _ dates: ClosedRange<Date>, _ size: CGSize) -> CGFloat {
        let whole = dates.upperBound.timeIntervalSince(dates.lowerBound)
        return size.width * CGFloat(date.timeIntervalSince(dates.lowerBound) / whole)
    }

    private static func down(_ level: Double, _ levels: ClosedRange<Double>, _ size: CGSize) -> CGFloat {
        size.height * CGFloat((levels.upperBound - level) / (levels.upperBound - levels.lowerBound))
    }

    /// Half a dot: big for a few workouts, small for years of them, so they stay apart.
    static func radius(_ count: Int) -> CGFloat {
        switch count {
        case ...4: 7
        case ...30: 5.5
        case ...120: 3.3
        default: 2.4
        }
    }
}
