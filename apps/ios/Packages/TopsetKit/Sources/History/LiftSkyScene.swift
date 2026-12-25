import DesignSystem
import SwiftUI
import Training

/// The top of a lift's page: a dot for every workout across the sky, the
/// plate behind the weight now, the lifter on the ground, and the words over
/// and under them. Before the first workout the lifter stands there larger.
struct LiftSkyScene: View {
    /// Where the scene is on the screen.
    struct Place: Equatable {
        /// The status and navigation bars' height.
        let top: CGFloat
        /// The spare width each side of the page on a wide display, which the sky fills.
        let margin: CGFloat
        let width: CGFloat
    }

    let exerciseID: String
    let title: String
    /// Nil while the workouts are being read.
    let lift: LiftDots?
    /// There are no workouts to draw.
    let isEmpty: Bool
    /// "Your first time", in place of the weight while there are none.
    var emptyNote: String?
    let place: Place
    let light: TrailLight
    @Binding var selected: LiftDots.Dot?

    @Environment(\.dynamicTypeSize) private var typeSize

    /// The ground that runs on under the page's rounded top.
    static let tuck: CGFloat = Radius.xl
    /// The sky and the lifter while there are no dots.
    private static let emptyHeight: CGFloat = 270
    private static let emptyFigure: CGFloat = 170

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            words
                .foregroundStyle(light.ink)
                .padding(.horizontal, Space.s5)
                .padding(.top, place.top + Space.s1)
            chart
                .frame(height: isEmpty ? Self.emptyHeight : SkyPlot.height)
                .anchorPreference(key: PlotBounds.self, value: .bounds) { $0 }
            SkyGround(lift: isEmpty ? nil : lift, width: place.width, light: light)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s4 + Self.tuck)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .backgroundPreferenceValue(PlotBounds.self) { bounds in
            GeometryReader { proxy in
                if let bounds { sky(over: proxy[bounds]) }
            }
        }
    }

    // MARK: The picture

    private var plot: SkyPlot? {
        lift.map { SkyPlot($0, size: CGSize(width: place.width, height: SkyPlot.height)) }
    }

    private func sky(over chart: CGRect) -> some View {
        let plot = plot
        // Until the dots are read the plate waits where the latest one is on most lifts.
        var plate = CGPoint(x: place.width - SkyPlot.trailing, y: SkyPlot.top)
        var lifter = plot?.lifter ?? place.width - 102
        if isEmpty {
            lifter = place.width * 0.6
            plate = CGPoint(x: lifter, y: Self.emptyHeight * 0.4)
        } else if let plot, let lift, let mark = lift.mark {
            plate = plot.point(mark, lift.measure)
        }
        return LiftSky(
            exerciseID, light: light, floor: chart.maxY,
            plate: CGPoint(x: plate.x + place.margin, y: plate.y + chart.minY), lifter: lifter + place.margin,
            figure: isEmpty ? Self.emptyFigure : SkyPlot.figure
        )
        .padding(.horizontal, -place.margin)
    }

    @ViewBuilder private var chart: some View {
        if !isEmpty, let lift, let plot, !lift.dots.isEmpty {
            SkyChart(lift: lift, plot: plot, ink: light.ink, selected: $selected)
                .overlay(alignment: .topLeading) {
                    // The first weight, for how far up the rest have come. The largest text has no room for it.
                    if !typeSize.isAccessibilitySize, let first = lift.line.first, first.id != lift.mark?.id {
                        let dot = plot.point(first, lift.measure)
                        Text(verbatim: lift.measure.number(first.value))
                            .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
                            .foregroundStyle(light.ink)
                            .inFixedShape()
                            .fixedSize()
                            .position(x: max(dot.x, SkyPlot.leading), y: dot.y + Space.s5)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
        } else {
            Color.clear
        }
    }

    // MARK: The words

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title).font(.topsetTitle3)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if isEmpty {
                if let emptyNote { Text(verbatim: emptyNote).font(.topsetBody) }
            } else {
                // Held open while the workouts are read, so nothing moves when they are.
                let words = lift.map { SkyWords($0, touched: selected) }
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: words?.number ?? " ").numberStyle(.hero)
                        .contentTransition(.numericText())
                    if let unit = words?.unit { Text(verbatim: unit).font(.topsetTitle2) }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                change(words)
                    .font(.topsetBody)
                    // One line, so touching a dot never moves the chart.
                    .maxLines(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "↑ 10 lb since Jan 5", or a note.
    private func change(_ words: SkyWords?) -> Text {
        switch words?.change {
        case .better(let size, let since):
            let arrow = Image(systemName: words?.goesDown == true ? "arrow.down" : "arrow.up")
            let gain = Text("\(arrow) \(size)").fontWeight(.semibold)
            return Text("\(gain) \(Text(verbatim: since))")
        case .note(let text): return Text(verbatim: text)
        case nil: return Text(verbatim: " ")
        }
    }
}

/// Where the dots are in the scene, for the sky behind them.
private nonisolated struct PlotBounds: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}
