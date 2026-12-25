import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A dot for each day out, as high as its miles: dots close together mean
/// often, a gap means time off. A first week's dots stand on a stem with their
/// distance over them. Touch and hold to read a day; the card above shows it.
struct MilesDotChart: View {
    let miles: MilesDots
    /// "mi" or "km".
    let unit: String
    @Binding var selected: RunDay?

    static let height: CGFloat = 196

    @State private var touched: Date?

    var body: some View {
        let isLong = miles.dates.upperBound.timeIntervalSince(miles.dates.lowerBound) > 60 * 86_400
        return Chart {
            ForEach(miles.dots) { dot in marks(dot) }
            if let selected {
                RuleMark(x: .value("Date", MilesDots.noon(selected.date, .current))).foregroundStyle(Palette.ink2)
            }
        }
        .chartXSelection(value: $touched)
        .chartXScale(domain: miles.dates)
        // Room over the top line for a dot's distance.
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
                AxisValueLabel(format: format(isLong: isLong), centered: false, anchor: isNamed ? .top : nil)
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

    private var isNamed: Bool { miles.dayCount <= MilesDots.named }

    private func format(isLong: Bool) -> Date.FormatStyle {
        if isNamed { return .dateTime.weekday(.abbreviated) }
        return isLong ? .dateTime.month(.abbreviated) : .dateTime.day().month(.abbreviated)
    }

    @ChartContentBuilder
    private func marks(_ dot: MilesDots.Dot) -> some ChartContent {
        let color = dot.isWalk ? Palette.dataWalk : Palette.dataRun
        if miles.isFew {
            RuleMark(x: .value("Date", dot.date), yStart: .value("Floor", 0), yEnd: .value("Distance", dot.distance))
                .foregroundStyle(color.opacity(0.3))
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        PointMark(x: .value("Date", dot.date), y: .value("Distance", dot.distance))
            .foregroundStyle(color)
            .symbolSize(miles.isFew ? 150 : 50)
            .annotation(position: .top, spacing: Space.s1) {
                if miles.isFew {
                    Text(verbatim: dot.distance.formatted(.number.precision(.fractionLength(1))))
                        .font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
                }
            }
    }

    private var audio: ChartAudio {
        ChartAudio(
            title: String(localized: "Distance each day"), measure: String(localized: "Distance"), unit: unit,
            points: miles.dots.map { ChartAudio.Point(date: $0.date, value: $0.distance) }, continuous: false)
    }
}
