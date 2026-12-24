import DesignSystem
import SwiftUI
import Training

/// A class's time over the last four weeks and how often it was done, over
/// the last 12 weeks as bars. At the largest text sizes the figures stand alone.
struct CardioWeeksCard: View {
    let weeks: CardioWeeks

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s4) {
                FigureRow {
                    ChartFigure(
                        title: String(localized: "Last 4 weeks"), value: lengthText(weeks.recent),
                        detail: ChartFigure.text(weeks.change))
                    ChartFigure(
                        title: String(localized: "Frequency"), value: weeks.frequency.value,
                        unit: weeks.frequency.unit,
                        detail: Text(verbatim: weeks.frequency.detail).foregroundStyle(Palette.ink2))
                }
                if !typeSize.isAccessibilitySize, weeks.chart.count(where: { $0.seconds > 0 }) > 1 {
                    CardioWeekBars(weeks: weeks.chart)
                }
            }
        }
    }
}
