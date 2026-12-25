import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// How far this week and on how many days, over a dot for each day out in the
/// last 12 weeks. Touching a dot swaps the figures for that day's. One day out
/// is told by the figures alone, as is every day at the largest text sizes.
struct MilesDotsCard: View {
    let page: RunsAndWalksPage
    let words: RunningWords

    @State private var selected: RunDay?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s4) {
                // Both stay in place, so touching a dot never moves the chart.
                ZStack(alignment: .topLeading) {
                    figures.opacity(selected == nil ? 1 : 0).accessibilityHidden(selected != nil)
                    if let selected { day(selected) }
                }
                if !typeSize.isAccessibilitySize, page.miles.days.count > 1 {
                    MilesDotChart(miles: page.miles, unit: words.unit.rawValue, selected: $selected)
                    if page.miles.hasBoth { CardioLegend(families: [.run, .walk], words: words) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var figures: some View {
        let distance = words.distance(page.thisWeek?.metres ?? 0)
        let days = page.daysThisWeek
        return FigureRow {
            ChartFigure(
                title: String(localized: "This week"), value: distance.value, unit: distance.unit,
                detail: quiet(words.besideThisWeek(page.chart)))
            ChartFigure(
                title: String(localized: "Frequency"), value: "\(days)",
                unit: days == 1 ? String(localized: "day") : String(localized: "days"),
                detail: quiet(days == 0 ? String(localized: "This week") : words.counts(page.thisWeek)))
        }
    }

    private func day(_ day: RunDay) -> some View {
        let distance = words.distance(day.metres)
        return ChartFigure(
            title: words.date(day.date), value: distance.value, unit: distance.unit, detail: quiet(words.day(day)))
    }

    private func quiet(_ text: String) -> Text { Text(verbatim: text).foregroundStyle(Palette.ink2) }
}
