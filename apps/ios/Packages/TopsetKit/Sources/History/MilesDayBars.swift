import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A bar for each day out, as high as its miles: runs at the foot and walks on
/// top. A gap means a day off. A first week's bars have their distance over
/// them. Touch and hold to read a day; the card above shows it.
struct MilesDayBars: View {
    let miles: MilesDays
    /// "mi" or "km".
    let unit: String
    @Binding var selected: RunDay?

    static let height: CGFloat = 196

    @State private var touched: Date?

    var body: some View {
        Chart(miles.bars) { bar in mark(bar) }
            .chartXSelection(value: $touched)
            .chartXScale(domain: miles.dates)
            // Room over the top line for a day's distance.
            .chartYScale(domain: 0...miles.axis.top, range: .plotDimension(startPadding: 0, endPadding: 20))
            .chartYAxis {
                AxisMarks(position: .trailing, values: miles.axis.lines) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(Palette.separator)
                    AxisValueLabel(horizontalSpacing: Space.s2) {
                        if let line = value.as(Double.self) {
                            Text(verbatim: line == miles.axis.top ? "\(line.formatted()) \(unit)" : line.formatted())
                        }
                    }
                    .foregroundStyle(Palette.ink2)
                }
            }
            .chartXAxis {
                AxisMarks(values: miles.ticks()) { _ in
                    AxisValueLabel(format: format, centered: false, anchor: miles.isNamed ? .top : nil)
                        .foregroundStyle(Palette.ink2)
                }
            }
            .inFixedShape()
            .frame(height: Self.height)
            .onChange(of: touched) { _, date in selected = date.flatMap { miles.nearest($0) } }
            .cue(.selection, trigger: selected?.id)
            .accessibilityLabel(Text("Distance each day"))
            .accessibilityChartDescriptor(audio)
    }

    private var format: Date.FormatStyle {
        miles.isNamed ? .dateTime.weekday(.abbreviated) : .dateTime.day().month(.abbreviated)
    }

    private func mark(_ bar: MilesDays.Bar) -> some ChartContent {
        BarMark(
            x: .value("Date", bar.date, unit: .day), y: .value("Distance", bar.distance),
            width: miles.isNamed ? .fixed(28) : .ratio(0.7)
        )
        .foregroundStyle(bar.isWalk ? Palette.dataWalk : Palette.dataRun)
        .cornerRadius(miles.isNamed ? 8 : 3)
        .opacity(isQuiet(bar) ? 0.35 : 1)
        .annotation(position: .top, spacing: Space.s1) {
            if miles.isNamed, let total = bar.total {
                Text(verbatim: total.formatted(.number.precision(.fractionLength(1))))
                    .font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
            }
        }
    }

    /// Every day but the one being touched steps back.
    private func isQuiet(_ bar: MilesDays.Bar) -> Bool {
        guard let selected else { return false }
        return !Calendar.current.isDate(bar.date, inSameDayAs: selected.date)
    }

    private var audio: ChartAudio {
        ChartAudio(
            title: String(localized: "Distance each day"), measure: String(localized: "Distance"), unit: unit,
            points: miles.bars.compactMap { bar in
                bar.total.map { ChartAudio.Point(date: bar.date, value: $0) }
            }, continuous: false)
    }
}
