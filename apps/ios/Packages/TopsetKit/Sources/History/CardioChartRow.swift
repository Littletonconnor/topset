import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// One chart in a cardio page's card: what it is over how that moved, its number at the
/// right, and a bar for each day, week, month or year with the last one's own number over it.
/// Touch another to read that. A span with a single bar has only its number.
struct CardioChartRow: View {
    let chart: CardioChart

    @State private var touched: String?

    private static let height: CGFloat = 112
    /// Room over the tallest bar for its number.
    private static let headroom = 1.24

    var body: some View {
        let bar = chart.bars.first { $0.id == touched && !$0.isEmpty }
        VStack(alignment: .leading, spacing: Space.s1) {
            SideBySide(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: chart.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    if moved != nil || chart.isDrawn {
                        // Its line is kept, so a touch never moves the bars.
                        (bar.map { Text(verbatim: $0.name) } ?? moved ?? Text(verbatim: " "))
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            .maxLines(2)
                    }
                }
            } trailing: {
                number
            }
            if chart.isDrawn {
                bars(marked: bar?.id ?? chart.marked)
                    .inFixedShape()
                    .frame(height: Self.height)
            }
        }
        .monospacedDigit()
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cue(.selection, trigger: bar?.id)
        .onChange(of: chart) { touched = nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: chart.title))
        .accessibilityValue(Text(verbatim: spoken))
        .accessibilityChartDescriptor(audio)
    }

    private var number: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
            Text(verbatim: chart.number).font(.topsetTitle2)
            if let unit = chart.unit { Text(verbatim: unit).font(.topsetCallout) }
        }
        .foregroundStyle(Palette.ink)
        .lineLimit(1)
        .fixedSize()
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
        Chart {
            ForEach(chart.bars) { bar in
                if bar.isEmpty {
                    PointMark(x: .value("When", bar.id), y: .value(chart.title, 0.03))
                        .symbolSize(14)
                        .foregroundStyle(Palette.separator)
                } else {
                    BarMark(x: .value("When", bar.id), y: .value(chart.title, bar.share), width: .ratio(0.7))
                        .cornerRadius(chart.bars.count > 12 ? 2 : 4)
                        .foregroundStyle(bar.id == marked ? Palette.accent : Palette.accent.opacity(0.3))
                        .annotation(
                            position: .top, spacing: 3,
                            overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                        ) {
                            if bar.id == marked {
                                Text(verbatim: bar.number)
                                    .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
                                    .foregroundStyle(Palette.ink)
                                    .fixedSize()
                            }
                        }
                }
            }
        }
        .chartXSelection(value: $touched)
        .chartYScale(domain: 0...Self.headroom)
        // Every day keeps its place, those with nothing in them too.
        .chartXScale(domain: chart.bars.map(\.id))
        .chartXAxis { labels(marked: marked) }
        .chartYAxis(.hidden)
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
