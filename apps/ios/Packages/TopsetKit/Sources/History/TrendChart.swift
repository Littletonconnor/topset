import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One line through a lift's sessions, the way Health draws a trend: green,
/// with a soft fill under it, the latest session as a dot. Time off of three
/// weeks or more is shaded and labelled "Off", and the line breaks across
/// it. Touch and hold to read a session; the card above shows it.
struct TrendChart: View {
    /// The Audio Graph's words: the chart's name, the y axis's, and the unit.
    struct Audio {
        var title = String(localized: "Each workout")
        var measure = String(localized: "Value")
        var unit = ""
    }

    struct Point: Hashable, Identifiable, Sendable {
        let id: String
        let date: Date
        /// In the unit the axis reads: the lifter's weight unit, seconds or metres.
        let value: Double
    }

    let points: [Point]
    var gaps: [ExerciseHistory.Gap] = []
    /// Dots at every session instead of a filled area: the top set chart.
    var dots = false
    /// The y axis's label for a value.
    let axis: (Double) -> String
    /// What VoiceOver's Audio Graph calls the chart and reads after each value.
    var audio = Audio()
    var height: CGFloat = 180
    /// The dates the x axis spans; nil fits the points. Stacked charts share one.
    var dates: ClosedRange<Date>?
    /// Month labels under the chart; a stack draws them under its last chart only.
    var showsDates = true
    /// Seconds between the y axis's labels, for an axis of times; nil lets the chart pick.
    var yStride: Double?
    @Binding var selected: Point?
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var touched: Date?

    var body: some View {
        let runs = Self.runs(points, gaps: gaps)
        let fill = !dots && gaps.isEmpty
        let domain = Self.domain(points)
        return Chart {
            ForEach(gaps, id: \.start) { gap in
                RectangleMark(xStart: .value("Off from", gap.start), xEnd: .value("Off to", gap.end))
                    .foregroundStyle(Palette.fillControl)
                    .annotation(
                        position: .overlay, alignment: .bottom,
                        overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                    ) {
                        // One line even over a band narrower than the word, at the
                        // band's foot, clear of a line that climbs over the top.
                        Text("Off").font(.caption2.weight(.semibold)).foregroundStyle(Palette.ink2)
                            .lineLimit(1).fixedSize().padding(.bottom, Space.s1)
                    }
            }
            ForEach(points) { point in
                if fill {
                    AreaMark(
                        x: .value("Date", point.date), yStart: .value("Floor", domain.lowerBound),
                        yEnd: .value("Value", point.value)
                    )
                    .foregroundStyle(
                        .linearGradient(
                            colors: [Palette.statusUp.opacity(0.28), Palette.statusUp.opacity(0)], startPoint: .top,
                            endPoint: .bottom))
                }
                LineMark(
                    x: .value("Date", point.date), y: .value("Value", point.value),
                    series: .value("Run", runs[point.id] ?? 0)
                )
                .foregroundStyle(Palette.statusUp)
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                if dots || point.id == points.last?.id {
                    PointMark(x: .value("Date", point.date), y: .value("Value", point.value))
                        .foregroundStyle(Palette.statusUp)
                        .symbolSize(point.id == points.last?.id ? 70 : 30)
                }
            }
            if let selected {
                RuleMark(x: .value("Date", selected.date)).foregroundStyle(Palette.ink2)
                PointMark(x: .value("Date", selected.date), y: .value("Value", selected.value))
                    .foregroundStyle(Palette.statusUp)
                    .symbolSize(110)
            }
        }
        .chartXSelection(value: $touched)
        .chartYScale(domain: domain)
        .modifier(DateScale(dates: xDomain))
        .chartYAxis {
            AxisMarks(position: .trailing, values: yStride.map { .stride(by: $0) } ?? .automatic(desiredCount: 4)) {
                value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3])).foregroundStyle(Palette.separator)
                AxisValueLabel(horizontalSpacing: Space.s2) {
                    if let number = value.as(Double.self) { Text(verbatim: axis(number)) }
                }
                .foregroundStyle(Palette.ink3)
            }
        }
        .chartXAxis {
            AxisMarks(values: xTicks) { _ in
                if showsDates {
                    AxisValueLabel(
                        format: isLong ? .dateTime.month(.abbreviated) : .dateTime.day().month(.abbreviated)
                    )
                    .foregroundStyle(Palette.ink3)
                }
            }
        }
        .frame(height: height)
        .onChange(of: touched) { _, date in
            selected = date.flatMap { Self.nearest($0, in: points) }
        }
        .cue(.selection, trigger: selected?.id)
        .accessibilityChartDescriptor(
            ChartAudio(
                title: audio.title, measure: audio.measure,
                points: points.map { ChartAudio.Point(date: $0.date, value: $0.value) }
            ) { [words = voiceOver ? spokenWords : [:], unit = audio.unit] value in
                words[value] ?? ChartAudio.spoken(value, unit: unit)
            })
    }

    /// Each point's value in the axis's own words and unit, so VoiceOver reads
    /// it as the screen shows it. Built only while VoiceOver is on.
    private var spokenWords: [Double: String] {
        let unit = audio.unit
        return Dictionary(
            points.map { point in
                let text = axis(point.value)
                return (point.value, unit.isEmpty ? text : "\(text) \(unit)")
            }
        ) { first, _ in first }
    }

    /// Which unbroken run each point is in: a gap starts a new one.
    static func runs(_ points: [Point], gaps: [ExerciseHistory.Gap]) -> [String: Int] {
        var run = 0
        var result: [String: Int] = [:]
        var previous: Date?
        for point in points {
            if let previous, gaps.contains(where: { $0.start >= previous && $0.end <= point.date }) { run += 1 }
            result[point.id] = run
            previous = point.date
        }
        return result
    }

    /// Room above and below the line, so it never touches the card's edges.
    static func domain(_ points: [Point]) -> ClosedRange<Double> {
        let values = points.map(\.value)
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let pad = max((high - low) * 0.15, max(abs(high) * 0.02, 1))
        return (low - pad)...(high + pad)
    }

    /// Whether the line covers more than about two months, so the axis names months.
    static func isLong(_ points: [Point]) -> Bool {
        guard let first = points.first, let last = points.last else { return false }
        return last.date.timeIntervalSince(first.date) > 60 * 86_400
    }

    /// The session closest to a date, by binary search over the sorted points.
    static func nearest(_ date: Date, in points: [Point]) -> Point? {
        guard !points.isEmpty else { return nil }
        var low = 0
        var high = points.count - 1
        while low < high {
            let mid = (low + high) / 2
            if points[mid].date < date { low = mid + 1 } else { high = mid }
        }
        guard low > 0 else { return points[low] }
        let before = points[low - 1]
        let after = points[low]
        return date.timeIntervalSince(before.date) <= after.date.timeIntervalSince(date) ? before : after
    }
}

extension TrendChart {
    /// The dates the points span.
    fileprivate var pointRange: ClosedRange<Date> {
        (points.first?.date ?? .now)...(points.last?.date ?? .now)
    }

    /// Points within a couple of weeks of each other are drawn over whole days.
    fileprivate var isFewDays: Bool { dates == nil && ChartTicks.isFewDays(pointRange) }

    /// The x scale's dates: the shared range, whole days for a few days, else the points'.
    fileprivate var xDomain: ClosedRange<Date>? {
        if let dates { return dates }
        return isFewDays ? ChartTicks.wholeDays(pointRange) : nil
    }

    /// Where the date labels go: under each day for a few days, else months or weeks.
    fileprivate var xTicks: [Date] {
        if isFewDays { return ChartTicks.days(in: ChartTicks.wholeDays(pointRange)) }
        return ChartTicks.dates(in: dates ?? pointRange)
    }

    /// Whether the axis spans more than about two months, so it names months.
    fileprivate var isLong: Bool {
        if let dates { return dates.upperBound.timeIntervalSince(dates.lowerBound) > 60 * 86_400 }
        return Self.isLong(points)
    }
}

/// Hard sets each week as bars, this week bright, the weekly average as a
/// dashed line.
struct WeekBars: View {
    let weeks: [WeekSets.Week]
    let average: Double

    var body: some View {
        Chart {
            ForEach(weeks) { week in
                BarMark(x: .value("Week", week.start, unit: .weekOfYear), y: .value("Hard sets", week.sets))
                    .foregroundStyle(Palette.statusUp.opacity(week.id == weeks.last?.id ? 1 : 0.55))
                    .cornerRadius(Radius.sm / 3)
            }
            if average > 0 {
                RuleMark(y: .value("Average", average))
                    .foregroundStyle(Palette.ink2)
                    .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3])).foregroundStyle(Palette.separator)
                AxisValueLabel().foregroundStyle(Palette.ink3)
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated)).foregroundStyle(Palette.ink3)
            }
        }
        .frame(height: 170)
        .accessibilityElement()
        .accessibilityLabel(Text("Hard sets each week"))
        .accessibilityValue(Text(verbatim: "Average \(WeekSets.setsText(average)) a week"))
        .accessibilityChartDescriptor(
            ChartAudio(
                title: String(localized: "Hard sets each week"), measure: String(localized: "Hard sets"),
                unit: String(localized: "sets"),
                points: weeks.map { ChartAudio.Point(date: $0.start, value: $0.sets) }, continuous: false))
    }
}
