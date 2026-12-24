import Accessibility
import Charts
import DesignSystem
import SwiftUI
import Training

/// A dot for every workout at the weight lifted, over a quiet line that steps
/// as the weight does, or for every ride at its speed over one that joins them: dots close together mean often, a gap means time off.
/// Touch and hold to read a workout; the card above shows it. `LiftDots` works
/// everything out beforehand, so a touch only draws.
struct DotChart: View {
    let lift: LiftDots
    var color = Palette.statusUp
    /// A second lifter's dots, drawn small and grey behind these.
    var behind: LiftDots?
    @Binding var selected: LiftDots.Dot?

    static let height: CGFloat = 200

    @State private var touched: Date?

    var body: some View {
        let range = Self.union(lift.dates, behind?.dates) ?? Date.now...Date.now
        let isFewDays = ChartTicks.isFewDays(range)
        let dates = isFewDays ? ChartTicks.wholeDays(range) : range
        let isLong = range.upperBound.timeIntervalSince(range.lowerBound) > 60 * 86_400
        return Chart {
            if let behind { marks(behind, name: "behind", color: Palette.ink3, size: 12) }
            marks(lift, name: "own", color: color, size: Self.dotSize(lift.dots.count))
            ForEach(lift.labelled) { dot in
                PointMark(x: .value("Date", dot.date), y: .value(lift.measure.title, dot.value))
                    .symbolSize(0)
                    .annotation(position: .top, spacing: Space.s2) {
                        Text(verbatim: lift.measure.number(dot.value))
                            .font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
                    }
            }
            if let selected {
                RuleMark(x: .value("Date", selected.date)).foregroundStyle(Palette.ink2)
                PointMark(x: .value("Date", selected.date), y: .value(lift.measure.title, selected.value))
                    .foregroundStyle(color)
                    .symbolSize(130)
            }
        }
        .chartXSelection(value: $touched)
        .chartYScale(domain: TrendChart.domain(Self.union(lift.values, behind?.values) ?? 0...1))
        .modifier(DateScale(dates: dates))
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3])).foregroundStyle(Palette.separator)
                AxisValueLabel(horizontalSpacing: Space.s2) {
                    if let number = value.as(Double.self) { Text(verbatim: lift.measure.number(number)) }
                }
                .foregroundStyle(Palette.ink2)
            }
        }
        .chartXAxis {
            AxisMarks(values: isFewDays ? ChartTicks.days(in: dates) : ChartTicks.dates(in: dates)) { _ in
                AxisValueLabel(format: isLong ? .dateTime.month(.abbreviated) : .dateTime.day().month(.abbreviated))
                    .foregroundStyle(Palette.ink2)
            }
        }
        .inFixedShape()
        .frame(height: Self.height)
        .onChange(of: touched) { _, date in selected = date.flatMap { lift.nearest($0) } }
        .cue(.selection, trigger: selected?.id)
        .accessibilityChartDescriptor(DotAudio(lift: lift))
    }

    @ChartContentBuilder
    private func marks(_ lift: LiftDots, name: String, color: Color, size: CGFloat) -> some ChartContent {
        ForEach(lift.line) { dot in
            LineMark(
                x: .value("Date", dot.date), y: .value(lift.measure.title, dot.value), series: .value("Lifter", name)
            )
            .interpolationMethod(lift.measure.isSteady ? .stepEnd : .linear)
            .foregroundStyle(color.opacity(0.45))
            .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
        ForEach(lift.dots) { dot in
            PointMark(x: .value("Date", dot.date), y: .value(lift.measure.title, dot.value))
                .foregroundStyle(color.opacity(dot.isLight ? 0.4 : 1))
                .symbolSize(size)
        }
    }

    /// The range both fit in; the one there is when the other has none.
    static func union<Bound>(_ first: ClosedRange<Bound>?, _ second: ClosedRange<Bound>?) -> ClosedRange<Bound>? {
        guard let first, let second else { return first ?? second }
        return min(first.lowerBound, second.lowerBound)...max(first.upperBound, second.upperBound)
    }

    /// Big dots for a few workouts, small ones for years of them, so they stay apart.
    static func dotSize(_ count: Int) -> CGFloat {
        switch count {
        case ...12: 95
        case ...120: 30
        default: 14
        }
    }
}

/// The chart as VoiceOver's Audio Graph plays it, built only when it asks.
private struct DotAudio: AXChartDescriptorRepresentable {
    let lift: LiftDots

    func makeChartDescriptor() -> AXChartDescriptor {
        ChartAudio(
            title: String(localized: "Each workout"), measure: lift.measure.title,
            points: lift.dots.map { ChartAudio.Point(date: $0.date, value: $0.value) }, continuous: false
        ) { [measure = lift.measure] value in LiftDots.text(value, measure) }
        .makeChartDescriptor()
    }
}
