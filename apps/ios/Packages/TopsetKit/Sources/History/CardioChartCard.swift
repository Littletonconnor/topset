import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// One chart on a cardio page: what it is, the average, how that moved, and a
/// bar for each day, week, month or year. Touch a bar to read it in the number's place.
struct CardioChartCard: View {
    let chart: CardioChart

    @State private var touched: String?

    private static let height: CGFloat = 130
    /// What stands in for a day with nothing in it.
    private static let stub = 0.015

    var body: some View {
        let bar = chart.bars.first { $0.id == touched && !$0.isEmpty }
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: chart.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            number(bar?.number ?? chart.number, unit: unit(of: bar))
            if let moved {
                // One line, so a touch never moves the bars.
                (bar.map { Text(verbatim: $0.name) } ?? moved)
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .maxLines(1)
                    .minimumScaleFactor(0.7)
            }
            bars(marked: bar?.id ?? chart.marked)
                .inFixedShape()
                .frame(height: Self.height)
                .padding(.top, Space.s3)
        }
        .monospacedDigit()
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .cue(.selection, trigger: bar?.id)
        .onChange(of: chart) { touched = nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: chart.title))
        .accessibilityValue(Text(verbatim: spoken))
        .accessibilityChartDescriptor(audio)
    }

    /// A touched bar's day goes beside its number on a card with no line under it.
    private func unit(of bar: CardioChart.Bar?) -> String? {
        guard let bar else { return chart.unit }
        return moved == nil ? [bar.unit, bar.name].compactMap { $0 }.joined(separator: " · ") : bar.unit
    }

    private func number(_ number: String, unit: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
            Text(verbatim: number).font(.topsetTitle2)
            if let unit { Text(verbatim: unit).font(.topsetCallout) }
        }
        .foregroundStyle(Palette.ink)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    /// "↑ 1:28 faster than the year before" with the gain in green, or "8,120 last week".
    private var moved: Text? {
        guard let gained = chart.gained else { return chart.detail.map { Text(verbatim: $0) } }
        let size = Text("\(Image(systemName: "arrow.up")) \(gained)")
            .fontWeight(.semibold).foregroundStyle(Palette.statusUp)
        return Text("\(size) \(Text(verbatim: chart.detail ?? ""))")
    }

    // MARK: The bars

    private func bars(marked: String?) -> some View {
        Chart(chart.bars) { bar in
            BarMark(
                x: .value("When", bar.id), y: .value(chart.title, bar.isEmpty ? Self.stub : bar.share),
                width: .ratio(0.7)
            )
            .cornerRadius(chart.bars.count > 12 ? 2 : 4)
            .foregroundStyle(color(bar, marked: marked))
        }
        .chartXSelection(value: $touched)
        .chartYScale(domain: 0...1.0)
        .chartXAxis { labels(marked: marked) }
        .chartYAxis {
            AxisMarks(position: .trailing, values: chart.lines.map(\.share)) { value in
                AxisGridLine().foregroundStyle(Palette.separator)
                AxisValueLabel {
                    if let share = value.as(Double.self), let line = chart.lines.first(where: { $0.share == share }) {
                        Text(verbatim: line.text).font(.caption).foregroundStyle(Palette.ink2)
                    }
                }
            }
        }
    }

    private func color(_ bar: CardioChart.Bar, marked: String?) -> Color {
        if bar.isEmpty { return Palette.separator }
        return bar.id == marked ? Palette.accent : Palette.accent.opacity(0.35)
    }

    private func labels(marked: String?) -> some AxisContent {
        AxisMarks(values: chart.bars.filter { $0.label != nil }.map(\.id)) { value in
            AxisValueLabel(centered: true) {
                if let bar = chart.bars.first(where: { $0.id == value.as(String.self) }) {
                    Text(verbatim: bar.label ?? "")
                        .font(bar.id == marked ? .caption.weight(.semibold) : .caption)
                        .foregroundStyle(bar.id == marked ? Palette.ink : Palette.ink2)
                        .fixedSize()
                }
            }
        }
    }

    // MARK: Read aloud

    private var spoken: String {
        [[chart.number, chart.unit].compactMap { $0 }.joined(separator: " "), chart.gained, chart.detail]
            .compactMap { $0 }.joined(separator: ", ")
    }

    /// Plays the bars' heights, so a faster mile sounds higher, and says each one's own number.
    private var audio: ChartAudio {
        let full = chart.bars.filter { !$0.isEmpty }
        let words = Dictionary(full.map { ($0.share, $0.number) }) { first, _ in first }
        return ChartAudio(
            title: chart.title, measure: chart.title,
            points: full.map { .init(date: LocalDate.date(from: $0.id) ?? .now, value: $0.share) }, continuous: false
        ) { value in
            words[value] ?? ""
        }
    }
}
