import Charts
import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One measure over a chosen span: each entry a faint dot, the 7-day average a
/// purple line, ending on a filled dot. The chart's width is the span itself,
/// so a month reads as a month, and its axes say whole numbers and plain dates.
/// The span picker sits under the chart, like Stocks, and offers only the spans
/// that show something different: a lifter with two weeks of weigh-ins sees no
/// picker at all. Drag to read any day.
struct BodyChart: View {
    enum Span: String, CaseIterable, Identifiable {
        case month = "1M"
        case quarter = "3M"
        case year = "1Y"
        case all = "All"

        var id: String { rawValue }

        /// Days back from today, or nil for everything.
        var days: Int? {
            switch self {
            case .month: 30
            case .quarter: 90
            case .year: 365
            case .all: nil
            }
        }
    }

    /// `value` and `average` are in the lifter's unit, for plotting; the
    /// stored ones are pounds or inches, for the words.
    struct Point: Identifiable {
        var id: String
        var date: Date
        var value: Double
        var average: Double
        var storedValue: Double
        var storedAverage: Double
    }

    let kind: MetricKind
    /// One value a day, newest first, from `BodyQuery.days`.
    let days: [BodyQuery.Day]
    private let spans: [Span]
    @State private var span: Span
    @State private var selected: Date?

    init(kind: MetricKind, days: [BodyQuery.Day], now: Date = .now) {
        self.kind = kind
        self.days = days
        spans = Self.spans(days, now: now)
        _span = State(initialValue: Self.defaultSpan(days, now: now))
    }

    var body: some View {
        let now = Date.now
        let points = Self.points(days, kind: kind, span: shownSpan, now: now)
        let picked = selected.flatMap { Self.nearest($0, in: points) }
        VStack(spacing: Space.s4) {
            chart(points, picked: picked, now: now)
                .frame(height: 170)
                .cue(.selection, trigger: picked?.id)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: summary(points)))
                .accessibilityChartDescriptor(
                    ChartAudio(
                        title: BodyText.title(kind), measure: BodyText.title(kind),
                        points: points.map { ChartAudio.Point(date: $0.date, value: $0.average) }
                    ) { [kind, unit = WeightUnit.current] value in BodyText.spoken(kind, shown: value, unit: unit) })
            if spans.count > 1 {
                Picker("Span", selection: Binding(get: { shownSpan }, set: { span = $0 })) {
                    ForEach(spans) { Text(verbatim: $0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    /// The picked span while it's still offered; once deleted entries take a
    /// span away, the one the chart would open on.
    private var shownSpan: Span {
        spans.contains(span) ? span : Self.defaultSpan(days)
    }

    private func chart(_ points: [Point], picked: Point?, now: Date) -> some View {
        let yDomain = Self.domain(points)
        return Chart {
            ForEach(points) { point in
                PointMark(x: .value("Day", point.date), y: .value(BodyText.title(kind), point.value))
                    .symbolSize(18)
                    .foregroundStyle(Palette.dataBody.opacity(0.35))
            }
            ForEach(points) { point in
                LineMark(x: .value("Day", point.date), y: .value("7-day average", point.average))
                    .interpolationMethod(.monotone)
                    .foregroundStyle(Palette.dataBody)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            if let last = points.last {
                PointMark(x: .value("Day", last.date), y: .value("Latest", last.average))
                    .symbol { Circle().fill(Palette.dataBody).frame(width: 8, height: 8) }
            }
            if let picked {
                RuleMark(x: .value("Day", picked.date))
                    .foregroundStyle(Palette.ink3)
                    .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                        callout(picked)
                    }
            }
        }
        .chartXSelection(value: $selected)
        // The span's own width, with room at the end so the last dot clears
        // the axis labels.
        .chartXScale(
            domain: Self.xDomain(points, span: shownSpan, now: now), range: .plotDimension(endPadding: Space.s3)
        )
        .chartYScale(domain: yDomain)
        .chartYAxis {
            AxisMarks(position: .trailing, values: Self.yTicks(yDomain)) { _ in
                AxisGridLine().foregroundStyle(Palette.separator)
                AxisValueLabel(format: FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0)))
                    .foregroundStyle(Palette.ink2)
            }
        }
        .chartXAxis { xAxis }
    }

    /// A month reads its days ("Dec 7"), three months and a year their months,
    /// and everything its months with the year ("Feb 25").
    private var xAxis: some AxisContent {
        AxisMarks(values: Self.xTicks(shownSpan)) { _ in
            AxisValueLabel(format: Self.xFormat(shownSpan)).foregroundStyle(Palette.ink2)
        }
    }

    private func callout(_ point: Point) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: BodyText.text(kind, point.storedValue))
                .font(.topsetFootnote.weight(.semibold))
                .monospacedDigit()
            Text(verbatim: point.date.formatted(.dateTime.day().month(.abbreviated)))
                .font(.caption2)
                .foregroundStyle(Palette.ink2)
        }
        .padding(.horizontal, Space.s2)
        .padding(.vertical, Space.s1)
        .background(Palette.surface2, in: .rect(cornerRadius: Radius.sm))
    }

    private func summary(_ points: [Point]) -> String {
        guard let first = points.first, let last = points.last else { return "" }
        let from = BodyText.text(kind, first.storedAverage)
        return "\(BodyText.title(kind)), 7-day average from \(from) to \(BodyText.text(kind, last.storedAverage))"
    }
}
