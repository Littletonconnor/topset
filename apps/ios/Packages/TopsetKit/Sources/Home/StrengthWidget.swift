import Charts
import DesignSystem
import SwiftUI

/// Am I getting stronger? One lift's estimated max: the number, its change
/// over 12 weeks, and the line on medium and large.
struct StrengthWidget: View {
    let lift: HomeData.Lift?
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: lift.map { "Est. 1RM · \($0.name)" } ?? "Strength", systemImage: "chart.line.uptrend.xyaxis",
            tint: Palette.accentText, size: size, verdict: verdict
        ) {
            if let lift {
                if size == .small {
                    WidgetNumber(value: lift.e1rmLb.formatted(.number.precision(.fractionLength(0))), unit: "lb")
                } else {
                    HStack(alignment: .bottom, spacing: Space.s4) {
                        WidgetNumber(value: lift.e1rmLb.formatted(.number.precision(.fractionLength(0))), unit: "lb")
                        StrengthLine(points: lift.points)
                    }
                }
            } else {
                EmptyWidgetBody(sentence: "Your strongest lift shows here after your first workout.")
            }
        }
    }

    private var verdict: Verdict? {
        guard let lift else { return .neutral("No lifts yet") }
        guard let change = lift.changeLb else { return .neutral("First estimate") }
        let amount = abs(change).formatted(.number.precision(.fractionLength(0)))
        if change >= 2.5 { return .up("+\(amount) lb") }
        if change <= -2.5 { return .attention("−\(amount) lb") }
        return .neutral("Holding")
    }
}

/// A lift's estimated max over time: a smooth line in the training gradient.
struct StrengthLine: View {
    let points: [Double]

    var body: some View {
        Chart(Array(points.enumerated()), id: \.offset) { point in
            LineMark(x: .value("Session", point.offset), y: .value("Est. 1RM", point.element))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Palette.lineStart, Palette.lineMiddle, Palette.lineEnd], startPoint: .leading,
                        endPoint: .trailing))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
        .accessibilityHidden(true)
    }
}
