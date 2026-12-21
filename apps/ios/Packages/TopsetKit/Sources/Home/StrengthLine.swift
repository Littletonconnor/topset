import Charts
import DesignSystem
import SwiftUI

/// A small line through values over time, no axes: a highlight's est. max,
/// a finding's series, a weigh-in trend.
struct StrengthLine: View {
    let points: [Double]
    var lineWidth: CGFloat = 3

    var body: some View {
        Chart(Array(points.enumerated()), id: \.offset) { point in
            LineMark(x: .value("Workout", point.offset), y: .value("Est. max", point.element))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .foregroundStyle(Palette.accentText)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
        .accessibilityHidden(true)
    }
}
