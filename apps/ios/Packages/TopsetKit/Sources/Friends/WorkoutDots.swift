import DesignSystem
import SwiftUI

/// A column a week and a dot a workout, stacked from the bottom, with a faint mark for a week off.
/// The words beside it say the count, so VoiceOver skips it.
struct WorkoutDots: View {
    let weeks: DotWeeks
    let color: PlateColor
    /// Across one dot.
    var dot: CGFloat = 7
    /// Between two weeks; nil spreads them over the width there is.
    var gap: CGFloat? = 2.5
    /// Dots of room, so rows line up with each other; a busier week grows past it.
    var rows = 5

    private var step: CGFloat { dot + (dot * 0.3).rounded(.up) }
    private var height: CGFloat {
        let tallest = max(rows, weeks.weeks.max() ?? 0)
        return CGFloat(tallest - 1) * step + dot
    }

    var body: some View {
        Canvas { context, size in
            let across = Self.across(size.width, dot: dot)
            for (week, times) in weeks.weeks.enumerated() {
                let x = CGFloat(week) * across
                if times == 0 {
                    let mark = CGRect(x: x + dot * 0.3, y: size.height - dot * 0.7, width: dot * 0.4, height: dot * 0.4)
                    context.fill(Path(ellipseIn: mark), with: .color(Palette.ink3))
                }
                for place in 0..<times {
                    let y = size.height - dot - CGFloat(place) * step
                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: dot, height: dot)), with: .color(color.line))
                }
            }
        }
        .frame(width: gap.map { CGFloat(DotWeeks.count) * (dot + $0) - $0 }, height: height)
        .accessibilityHidden(true)
    }

    /// From one week's left edge to the next, with the last week's dot on the right edge.
    static func across(_ width: CGFloat, dot: CGFloat) -> CGFloat { (width - dot) / CGFloat(DotWeeks.count - 1) }
}
