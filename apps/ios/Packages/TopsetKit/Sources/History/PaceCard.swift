import DesignSystem
import Foundation
import SwiftUI
import Training

/// The mile (or km) time of each timed run, or walk, drawn like a lift's
/// trend with faster at the top: times are plotted as negative seconds so the
/// line climbs as they drop, and the axis reads whole minutes. The line above
/// names the newest one's time, or the one under a finger.
struct PaceCard: View {
    let paces: [RunsAndWalksPage.Pace]
    let walks: Bool
    let words: RunningWords
    @State private var selected: TrendChart.Point?

    var body: some View {
        if paces.count >= 2, let latest = paces.last {
            let shown = selected.flatMap { pick in paces.first { $0.id == pick.id } } ?? latest
            let plotted = paces.map { TrendChart.Point(id: $0.id, date: $0.date, value: -$0.seconds) }
            Card {
                VStack(alignment: .leading, spacing: Space.s2) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: words.paceTitle).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text(
                            verbatim:
                                "\(timeText(shown.seconds)) /\(words.unit.rawValue) · \(LiftRecords.day(shown.date))"
                        )
                        .monospacedDigit().font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .contentTransition(.numericText())
                    }
                    .accessibilityElement(children: .combine)
                    TrendChart(
                        points: plotted, dots: true, axis: { timeText(-$0) },
                        audio: .init(
                            title: words.chartLabel(walks: walks), measure: String(localized: "Time"),
                            unit: "/\(words.unit.rawValue)"),
                        height: 160, yStride: ChartTicks.timeStep(TrendChart.domain(plotted)), selected: $selected)
                }
            }
        }
    }
}
