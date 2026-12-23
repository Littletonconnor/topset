import Charts
import DesignSystem
import SwiftUI

/// A small line through values over time, no axes: a highlight's est. max,
/// a finding's series, a weigh-in trend.
struct StrengthLine: View {
    let points: [Double]
    var lineWidth: CGFloat = 3
    /// Green for an est. max, as on the lift's own page; blue for any other series.
    var tint = Palette.accentText

    /// The line's colour for a finding's figure, by what it measures.
    static func tint(_ metric: String) -> Color {
        metric == "e1rm" ? Palette.statusUp : Palette.accentText
    }

    var body: some View {
        Chart(Array(points.enumerated()), id: \.offset) { point in
            LineMark(x: .value("Workout", point.offset), y: .value("Est. max", point.element))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .foregroundStyle(tint)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
        .accessibilityHidden(true)
    }
}
