import Charts
import DesignSystem
import SwiftUI
import Training

/// A dot for every workout at the weight lifted, over a quiet line that steps
/// as the weight does: dots close together mean often, a gap means time off.
/// Touch and hold to read a workout; the card above shows it.
struct DotChart: View {
    /// Someone's dots and the colour they are drawn in.
    struct Series {
        let dots: [LiftDots.Dot]
        var color = Palette.statusUp
    }

    let series: Series
    /// A second lifter's dots, drawn small behind these.
    var behind: Series?
    let measure: LiftDots.Measure
    /// The dots that name their weight.
    var labelled: Set<String> = []
    @Binding var selected: LiftDots.Dot?

    static let height: CGFloat = 200

    @State private var touched: Date?

    private var points: [TrendChart.Point] { Self.points(series.dots) }

    var body: some View {
        let points = self.points
        let range = Self.range(points + Self.points(behind?.dots ?? []))
        let isFewDays = ChartTicks.isFewDays(range)
        let dates = isFewDays ? ChartTicks.wholeDays(range) : range
        let isLong = range.upperBound.timeIntervalSince(range.lowerBound) > 60 * 86_400
        return Chart {
            if let behind { marks(behind, name: "behind", size: 12) }
            marks(series, name: "own", size: Self.dotSize(series.dots.count))
            ForEach(series.dots.filter { labelled.contains($0.id) }) { dot in
                PointMark(x: .value("Date", dot.date), y: .value(measure.title, dot.value))
                    .symbolSize(0)
                    .annotation(position: .top, spacing: Space.s2) {
                        Text(verbatim: decimalText(dot.value))
                            .font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
                    }
            }
            if let selected {
                RuleMark(x: .value("Date", selected.date)).foregroundStyle(Palette.ink2)
                PointMark(x: .value("Date", selected.date), y: .value(measure.title, selected.value))
                    .foregroundStyle(series.color)
                    .symbolSize(130)
            }
        }
        .chartXSelection(value: $touched)
        .chartYScale(domain: TrendChart.domain(points + Self.points(behind?.dots ?? [])))
        .modifier(DateScale(dates: dates))
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3])).foregroundStyle(Palette.separator)
                AxisValueLabel(horizontalSpacing: Space.s2) {
                    if let number = value.as(Double.self) { Text(verbatim: decimalText(number)) }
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
        .onChange(of: touched) { _, date in
            selected = date.flatMap { TrendChart.nearest($0, in: points) }
                .flatMap { point in series.dots.first { $0.id == point.id } }
        }
        .cue(.selection, trigger: selected?.id)
        .accessibilityChartDescriptor(
            ChartAudio(
                title: String(localized: "Each workout"), measure: measure.title,
                points: points.map { ChartAudio.Point(date: $0.date, value: $0.value) },
                continuous: false
            ) { [measure] value in LiftDots.text(value, measure) })
    }

    @ChartContentBuilder
    private func marks(_ series: Series, name: String, size: CGFloat) -> some ChartContent {
        ForEach(series.dots.filter { !$0.isLight }) { dot in
            LineMark(
                x: .value("Date", dot.date), y: .value(measure.title, dot.value), series: .value("Lifter", name)
            )
            .interpolationMethod(.stepEnd)
            .foregroundStyle(series.color.opacity(0.45))
            .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
        ForEach(series.dots) { dot in
            PointMark(x: .value("Date", dot.date), y: .value(measure.title, dot.value))
                .foregroundStyle(series.color.opacity(dot.isLight ? 0.4 : 1))
                .symbolSize(size)
        }
    }

    private static func points(_ dots: [LiftDots.Dot]) -> [TrendChart.Point] {
        dots.map { TrendChart.Point(id: $0.id, date: $0.date, value: $0.value) }
    }

    /// The dates every dot falls in.
    static func range(_ points: [TrendChart.Point]) -> ClosedRange<Date> {
        let dates = points.map(\.date)
        let first = dates.min() ?? .now
        return first...(dates.max() ?? first)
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
