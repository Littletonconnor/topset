import Charts
import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One measure over a chosen span: each entry a faint dot, the 7-day average a
/// purple line, ending on a ringed dot. The span picker sits on top: a
/// native segmented control. Drag to read any day.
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
    @State private var span: Span = .quarter
    @State private var selected: Date?

    var body: some View {
        let points = Self.points(days, kind: kind, span: span)
        let picked = selected.flatMap { Self.nearest($0, in: points) }
        VStack(spacing: Space.s3) {
            Picker("Span", selection: $span) {
                ForEach(Span.allCases) { Text(verbatim: $0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            chart(points, picked: picked)
                .frame(height: 150)
                .cue(.selection, trigger: picked?.id)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: summary(points)))
                .accessibilityChartDescriptor(
                    ChartAudio(
                        title: BodyText.title(kind), measure: BodyText.title(kind),
                        points: points.map { ChartAudio.Point(date: $0.date, value: $0.average) }
                    ) { [words = spokenWords(points)] value in words[value] ?? decimalText(value) })
        }
    }

    /// Each 7-day average in the words the screen uses, for VoiceOver's Audio Graph.
    private func spokenWords(_ points: [Point]) -> [Double: String] {
        Dictionary(points.map { ($0.average, BodyText.spoken(kind, shown: $0.average)) }) { first, _ in first }
    }

    private func chart(_ points: [Point], picked: Point?) -> some View {
        Chart {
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
                    .symbol { Circle().fill(Palette.dataBody).frame(width: 10, height: 10) }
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
        .chartYScale(domain: Self.domain(points))
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Palette.separator)
                AxisValueLabel().foregroundStyle(Palette.ink2)
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated)).foregroundStyle(Palette.ink2)
            }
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

    /// The chart's points, oldest first, in the lifter's unit: each day's
    /// value and the average of the 7 days ending on it.
    static func points(_ days: [BodyQuery.Day], kind: MetricKind, span: Span, now: Date = .now) -> [Point] {
        let oldestFirst = days.reversed().map { $0 }
        let cutoff = span.days.map { LocalDay.adding(-$0, to: LocalDate.string(for: now)) }
        return oldestFirst.enumerated().compactMap { index, day in
            if let cutoff, day.localDate < cutoff { return nil }
            let from = LocalDay.adding(-(BodyTrend.averageDays - 1), to: day.localDate)
            let window = oldestFirst[...index].reversed().prefix { $0.localDate >= from }.map(\.value)
            let average = window.reduce(0, +) / Double(window.count)
            return Point(
                id: day.localDate, date: day.measuredAt, value: BodyText.shown(kind, day.value),
                average: BodyText.shown(kind, average), storedValue: day.value, storedAverage: average)
        }
    }

    static func nearest(_ date: Date, in points: [Point]) -> Point? {
        points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }

    /// A little room above and below, so the line never sits on the edge.
    static func domain(_ points: [Point]) -> ClosedRange<Double> {
        let values = points.flatMap { [$0.value, $0.average] }
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let pad = max((high - low) * 0.15, 0.5)
        return (low - pad)...(high + pad)
    }
}
