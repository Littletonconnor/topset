import DesignSystem
import SwiftUI

/// Every chart of a cardio page's span in one card.
struct CardioCharts: View {
    let charts: [CardioChart]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(charts) { chart in
                if chart.id != charts.first?.id {
                    Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                }
                CardioChartRow(chart: chart)
            }
        }
        .cardSurface()
    }
}
