import Charts
import DesignSystem
import Store
import SwiftUI
import Training

/// A lift's dots in the sky: one for every workout at the weight lifted, over
/// a faint line that steps as the weight does. They come in from the first
/// workout to the latest, which lands last, in blue. Touch and hold to read a workout; the words above show it.
struct SkyChart: View {
    let picture: SkyPicture
    let ink: Color
    @Binding var selected: LiftDots.Dot?

    @State private var touched: Date?

    var body: some View {
        SkyDots(lift: picture.lift, plot: picture.plot, ink: ink, touched: $touched)
            .mask {
                Arriving { progress in
                    // Past its edges, so no dot is ever cut.
                    Rectangle().padding(-Space.s4).scaleEffect(x: min(1, progress / 0.8), anchor: .leading)
                }
            }
            .background(alignment: .topLeading) { rule }
            .overlay(alignment: .topLeading) { mark }
            .onChange(of: touched) { _, date in selected = date.flatMap { picture.lift.nearest($0) } }
            .cue(.selection, trigger: selected?.id)
            .accessibilityChartDescriptor(DotAudio(lift: picture.lift))
    }

    /// The touched dot, or the latest, over the others in blue.
    @ViewBuilder private var mark: some View {
        if let dot = selected ?? picture.mark {
            let radius = SkyPlot.radius(picture.lift.dots.count)
            Arriving { progress in
                Circle().fill(Palette.plateBlue).strokeBorder(.white, lineWidth: 2.5)
                    .frame(width: 2 * (radius + 5.5), height: 2 * (radius + 5.5))
                    .scaleEffect(Turns.share(1, of: 2, at: progress))
            }
            .position(picture.plot.point(dot, picture.lift.measure))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    /// From the touched dot down to the ground.
    @ViewBuilder private var rule: some View {
        if let selected {
            let dot = picture.plot.point(selected, picture.lift.measure)
            Path { path in
                path.move(to: dot)
                path.addLine(to: CGPoint(x: dot.x, y: picture.plot.size.height))
            }
            .stroke(ink.opacity(0.5), lineWidth: 1.5)
        }
    }
}

/// Every dot and the line through them, a view of its own so touching one
/// doesn't draw them all again.
private struct SkyDots: View {
    let lift: LiftDots
    let plot: SkyPlot
    let ink: Color
    @Binding var touched: Date?

    var body: some View {
        let radius = SkyPlot.radius(lift.dots.count)
        Chart {
            ForEach(lift.line) { dot in
                LineMark(x: .value("Date", dot.date), y: .value(lift.measure.title, level(dot)))
                    .interpolationMethod(.stepEnd)
                    .foregroundStyle(ink.opacity(0.28))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            }
            ForEach(lift.dots) { dot in
                PointMark(x: .value("Date", dot.date), y: .value(lift.measure.title, level(dot)))
                    .foregroundStyle(ink.opacity(dot.isLight ? 0.4 : 1))
                    .symbolSize(.pi * radius * radius)
            }
        }
        // `plot` leaves the room around the dots, so the plate behind the latest is where the chart draws it.
        .chartXScale(domain: plot.dates, range: .plotDimension(padding: 0))
        .chartYScale(domain: plot.levels, range: .plotDimension(padding: 0))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXSelection(value: $touched)
    }

    private func level(_ dot: LiftDots.Dot) -> Double { SkyPlot.level(of: dot.value, lift.measure) }
}
