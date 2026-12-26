import DesignSystem
import SwiftUI

/// The top of a cardio page: the number that matters, a bar for each week,
/// day or mile standing on the ground, and the lifter beside them. Touch a bar to read it.
/// With no bars, as for a class, the lifter stands there larger.
struct CardioSkyScene: View {
    /// Whose drawing stands on the ground.
    let exerciseID: String
    /// Nil while it is read, and before the first one.
    let sky: CardioSky?
    /// The page's name, and what stands in for the number, while there is no sky.
    var title = ""
    var emptyNote: String?
    let place: SkyPlace
    let light: TrailLight

    @State private var touched: CardioSky.Bar.ID?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let plot = CardioSkyPlot(count: sky?.bars.count ?? 0, width: place.width)
        SkyStage(place: place, light: light, height: CardioSkyPlot.height) {
            words
        } chart: {
            bars(plot)
        } ground: {
            ground(plot)
        } sky: { chart in
            scenery(over: chart, plot)
        }
        .onChange(of: sky) { touched = nil }
        .cue(.selection, trigger: touched)
    }

    private func scenery(over chart: CGRect, _ plot: CardioSkyPlot) -> LiftSky {
        let isAlone = sky?.bars.isEmpty == true || emptyNote != nil
        let middle = isAlone ? plot.lifter : place.width - 113
        return LiftSky(
            exerciseID, light: light, floor: chart.maxY,
            plate: CGPoint(x: middle + place.margin, y: chart.maxY - CardioSkyPlot.plate),
            // While it is read the lifter waits where most pages have them, beside the bars.
            lifter: (isAlone ? plot.lifter : place.width - CardioSkyPlot.trailing / 2) + place.margin,
            figure: isAlone ? CardioSkyPlot.figureAlone : CardioSkyPlot.figure)
    }

    // MARK: The bars

    private func bars(_ plot: CardioSkyPlot) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            if let sky {
                ForEach(Array(zip(sky.bars, plot.middles)), id: \.0.id) { bar, middle in
                    column(bar, in: sky)
                        .frame(width: plot.barWidth)
                        // The whole column answers a touch, not only the bar.
                        .frame(width: plot.pitch)
                        .contentShape(.rect)
                        .onTapGesture {
                            guard !bar.isEmpty else { return }
                            touched = touched == bar.id ? nil : bar.id
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(verbatim: bar.name))
                        .accessibilityValue(Text(verbatim: "\(bar.number) \(bar.unit)"))
                        .position(x: middle, y: CardioSkyPlot.height / 2)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func column(_ bar: CardioSky.Bar, in sky: CardioSky) -> some View {
        let height = CardioSkyPlot.tallest * bar.share
        return SkyBar(height: height, isMarked: bar.id == (touched ?? sky.marked), light: light)
            .overlay(alignment: .bottom) {
                if let top = bar.top, !typeSize.isAccessibilitySize {
                    Text(verbatim: top)
                        .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
                        .foregroundStyle(light.ink)
                        .inFixedShape()
                        .fixedSize()
                        .padding(.bottom, height + 2)
                }
            }
            .frame(height: CardioSkyPlot.height)
            .motion(.tap, value: touched)
    }

    // MARK: The words

    private var words: some View {
        let bar = sky?.bars.first { $0.id == touched }
        return VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: sky?.title ?? title).font(.topsetTitle3)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if sky == nil, let emptyNote {
                Text(verbatim: emptyNote).font(.topsetBody).fixedSize(horizontal: false, vertical: true)
            } else {
                // Held open while it is read, so nothing moves when it is.
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: bar?.number ?? sky?.number ?? " ").numberStyle(.hero)
                        .contentTransition(.numericText())
                    if let unit = bar?.unit ?? sky?.unit { Text(verbatim: unit).font(.topsetTitle2) }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                Text(verbatim: bar?.name ?? sky?.note ?? " ")
                    .font(.topsetBody)
                    // One line, so touching a bar never moves the chart.
                    .maxLines(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func ground(_ plot: CardioSkyPlot) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if !typeSize.isAccessibilitySize, sky?.bars.isEmpty != true { labels(plot) }
            Text("\(Text(verbatim: sky?.ground ?? " ").fontWeight(.semibold))\(Text(verbatim: sky?.groundMore ?? ""))")
                .font(.topsetBody)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The days or miles, each under its bar.
    private func labels(_ plot: CardioSkyPlot) -> some View {
        // The line keeps its height with nothing on it.
        Text(verbatim: " ")
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay {
                GeometryReader { proxy in
                    ForEach(Array(zip(sky?.bars ?? [], plot.middles)), id: \.0.id) { bar, middle in
                        if let label = bar.label {
                            Text(verbatim: label).fixedSize().position(x: middle, y: proxy.size.height / 2)
                        }
                    }
                }
            }
            .font(.topsetFootnote)
            .foregroundStyle(light.groundInk)
            .inFixedShape()
            .accessibilityHidden(true)
    }
}
