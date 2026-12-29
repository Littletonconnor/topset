import DesignSystem
import SwiftUI

/// The top of one run's page: how far, a flag for each mile along the road,
/// and the lifter at its end. Touch a flag to read it.
struct CardioSkyScene: View {
    /// Whose drawing stands on the ground.
    let exerciseID: String
    let sky: CardioSky
    let place: SkyPlace
    let light: TrailLight

    @State private var touched: CardioSky.Mile.ID?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let plot = CardioSkyPlot(count: sky.miles.count, width: place.width)
        SkyStage(place: place, light: light, height: CardioSkyPlot.height) {
            words
        } chart: {
            flags(plot)
        } ground: {
            ground(plot)
        } sky: { chart in
            LiftSky(
                exerciseID, light: light, floor: chart.maxY,
                plate: CGPoint(x: plot.lifter - 12 + place.margin, y: chart.maxY - CardioSkyPlot.plate),
                lifter: plot.lifter + place.margin, figure: CardioSkyPlot.figure)
        }
        .onChange(of: sky) { touched = nil }
        .cue(.selection, trigger: touched)
    }

    // MARK: The flags

    private func flags(_ plot: CardioSkyPlot) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(Array(zip(sky.miles, plot.poles).enumerated()), id: \.element.0.id) { index, place in
                let (mile, pole) = place
                MileFlag(
                    height: CardioSkyPlot.tallest * mile.share, time: typeSize.isAccessibilitySize ? nil : mile.top,
                    isFastest: mile.id == sky.fastest, light: light, turn: (index, sky.miles.count)
                )
                // The one touched stands out while the big number is about it.
                .opacity(touched == nil || touched == mile.id ? 1 : 0.45)
                .motion(.tap, value: touched)
                .frame(width: plot.flagWidth, height: CardioSkyPlot.height)
                // All the way up answers a touch, not only the flag.
                .contentShape(.rect)
                .onTapGesture { touched = touched == mile.id ? nil : mile.id }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: mile.name))
                .accessibilityValue(Text(verbatim: "\(mile.number) \(mile.unit)"))
                .position(x: pole + plot.flagWidth / 2, y: CardioSkyPlot.height / 2)
            }
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: The words

    private var words: some View {
        let mile = sky.miles.first { $0.id == touched }
        return VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: sky.title).font(.topsetTitle3)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: mile?.number ?? sky.number).numberStyle(.hero)
                    .contentTransition(.numericText())
                Text(verbatim: mile?.unit ?? sky.unit).font(.topsetTitle2)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            Text(verbatim: mile?.name ?? sky.note)
                .font(.topsetBody)
                // One line, so touching a flag never moves the road.
                .maxLines(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }

    private func ground(_ plot: CardioSkyPlot) -> some View {
        VStack(spacing: Space.s1) {
            if !typeSize.isAccessibilitySize { labels(plot) }
            Text(verbatim: sky.caption)
                .font(.topsetFootnote)
                .foregroundStyle(light.groundInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s5)
        }
        .frame(maxWidth: .infinity)
    }

    /// The miles, each under its pole.
    private func labels(_ plot: CardioSkyPlot) -> some View {
        // The line keeps its height with nothing on it.
        Text(verbatim: " ")
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay {
                GeometryReader { proxy in
                    ForEach(Array(zip(sky.miles, plot.poles)), id: \.0.id) { mile, pole in
                        if let label = mile.label {
                            Text(verbatim: label).fixedSize().position(x: pole + 1.5, y: proxy.size.height / 2)
                        }
                    }
                }
            }
            .font(.topsetFootnote.weight(.semibold))
            .foregroundStyle(.white)
            .inFixedShape()
            .accessibilityHidden(true)
    }
}
