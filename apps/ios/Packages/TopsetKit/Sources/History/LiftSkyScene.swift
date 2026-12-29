import DesignSystem
import Store
import SwiftUI
import Training

/// The top of a lift's page: a dot for every workout across the sky, the
/// plate behind the weight now, the lifter on the ground, and the words over
/// and under them. Before the first workout the lifter stands there larger.
struct LiftSkyScene: View {
    let exerciseID: String
    let title: String
    /// Nil while the workouts are being read.
    let picture: SkyPicture?
    /// There are no workouts to draw.
    let isEmpty: Bool
    /// "Your first time", in place of the weight while there are none.
    var emptyNote: String?
    let place: SkyPlace
    let light: TrailLight
    @Binding var selected: LiftDots.Dot?

    @Environment(\.dynamicTypeSize) private var typeSize

    /// The sky and the lifter while there are no dots.
    private static let emptyHeight: CGFloat = 270
    private static let emptyFigure: CGFloat = 170

    var body: some View {
        SkyStage(place: place, light: light, height: isEmpty ? Self.emptyHeight : SkyPlot.height) {
            words
        } chart: {
            chart
        } ground: {
            SkyGround(picture: isEmpty ? nil : picture, width: place.width, light: light)
        } sky: { chart in
            sky(over: chart)
        }
    }

    // MARK: The picture

    private func sky(over chart: CGRect) -> LiftSky {
        // Until the dots are read the plate waits where the latest one is on most lifts.
        var plate = CGPoint(x: place.width - SkyPlot.trailing, y: SkyPlot.top)
        var lifter = picture?.plot.lifter ?? place.width - 102
        if isEmpty {
            lifter = place.width * 0.6
            plate = CGPoint(x: lifter, y: Self.emptyHeight * 0.4)
        } else if let picture, let mark = picture.mark {
            plate = picture.plot.point(mark, picture.lift.measure)
        }
        return LiftSky(
            exerciseID, light: light, floor: chart.maxY,
            plate: CGPoint(x: plate.x + place.margin, y: plate.y + chart.minY), lifter: lifter + place.margin,
            figure: isEmpty ? Self.emptyFigure : SkyPlot.figure)
    }

    @ViewBuilder private var chart: some View {
        if !isEmpty, let picture, !picture.lift.dots.isEmpty {
            let lift = picture.lift
            SkyChart(picture: picture, ink: light.ink, selected: $selected)
                .overlay(alignment: .topLeading) {
                    // The first weight, for how far up the rest have come. The largest text has no room for it.
                    if !typeSize.isAccessibilitySize, let first = lift.line.first, first.id != picture.mark?.id {
                        let dot = picture.plot.point(first, lift.measure)
                        Text(verbatim: lift.measure == .gain ? lift.gainText(first) : lift.measure.number(first.value))
                            .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
                            .onSky(light)
                            .inFixedShape()
                            .fixedSize()
                            // Under the dot from its left edge, never outside the line the page's words start on.
                            .offset(
                                x: max(dot.x - SkyPlot.radius(lift.dots.count), Space.s5), y: dot.y + Space.s3
                            )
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
                let words = picture?.words(touching: selected)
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
    private func change(_ words: LiftSkyWords?) -> Text {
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
