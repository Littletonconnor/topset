import Charts
import DesignSystem
import SwiftUI
import Training

/// A lift's dots in the sky: one for every workout at the weight lifted, over
/// a faint line that steps as the weight does. The latest is blue. Touch and
/// hold to read a workout; the words above show it.
struct SkyChart: View {
    let lift: LiftDots
    let plot: SkyPlot
    let ink: Color
    @Binding var selected: LiftDots.Dot?

    @State private var touched: Date?

    var body: some View {
        let mark = selected ?? lift.mark
        let others = lift.dots.filter { $0.id != mark?.id }
        let radius = SkyPlot.radius(lift.dots.count)
        return Chart {
            ForEach(lift.line) { dot in
                LineMark(x: .value("Date", dot.date), y: .value(lift.measure.title, level(dot)))
                    .interpolationMethod(.stepEnd)
                    .foregroundStyle(ink.opacity(0.28))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            }
            ForEach(others) { dot in
                PointMark(x: .value("Date", dot.date), y: .value(lift.measure.title, level(dot)))
                    .foregroundStyle(ink.opacity(dot.isLight ? 0.4 : 1))
                    .symbolSize(Self.area(radius))
            }
            if let mark {
                PointMark(x: .value("Date", mark.date), y: .value(lift.measure.title, level(mark)))
                    .foregroundStyle(.white)
                    .symbolSize(Self.area(radius + 5.5))
                PointMark(x: .value("Date", mark.date), y: .value(lift.measure.title, level(mark)))
                    .foregroundStyle(Palette.plateBlue)
                    .symbolSize(Self.area(radius + 3))
            }
        }
        // `plot` leaves the room around the dots, so the plate behind the latest is where the chart draws it.
        .chartXScale(domain: plot.dates, range: .plotDimension(padding: 0))
        .chartYScale(domain: plot.levels, range: .plotDimension(padding: 0))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXSelection(value: $touched)
        .background(alignment: .topLeading) { rule }
        .onChange(of: touched) { _, date in selected = date.flatMap { lift.nearest($0) } }
        .cue(.selection, trigger: selected?.id)
        .accessibilityChartDescriptor(DotAudio(lift: lift))
    }

    private func level(_ dot: LiftDots.Dot) -> Double { SkyPlot.level(of: dot.value, lift.measure) }

    /// From the touched dot down to the ground.
    @ViewBuilder private var rule: some View {
        if let selected {
            let dot = plot.point(selected, lift.measure)
            Path { path in
                path.move(to: dot)
                path.addLine(to: CGPoint(x: dot.x, y: plot.size.height))
            }
            .stroke(ink.opacity(0.5), lineWidth: 1.5)
        }
    }

    private static func area(_ radius: CGFloat) -> CGFloat { .pi * radius * radius }
}
