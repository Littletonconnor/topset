import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A hold's, carry's or cardio's page: its own best charted instead of an est. 1RM.
extension ExerciseScreen {
    /// A hold, carry or piece of cardio: its own best, records and sessions.
    @ViewBuilder
    func measurePage(_ history: ExerciseHistory) -> some View {
        if let best = measureBest {
            let points = history.points(.measure, since: period.start())
            ChartCard(
                period: $period, periods: periods,
                label:
                    "\(best.title) · \(selected.map { $0.date.formatted(.dateTime.month(.abbreviated).day()) } ?? period.words)",
                value: (selected?.value ?? points.last?.value).map { best.text($0, scale: history.scale) }
                    ?? "\u{2013}",
                detail: measureDetail(points, best: best, scale: history.scale)
            ) {
                if points.count >= 2 {
                    TrendChart(
                        points: points.map {
                            TrendChart.Point(id: $0.date.formatted(.iso8601), date: $0.date, value: $0.value)
                        },
                        axis: { best.text($0, scale: history.scale) }, selected: $selected)
                }
            }
            recordsAndSessions()
        }
    }

    private func measureDetail(_ points: [ExerciseHistory.Point], best: MeasureBest, scale: DistanceUnit)
        -> ChartDetail
    {
        guard selected == nil else { return .empty }
        guard points.count > 1, let first = points.first, let last = points.last else {
            return points.isEmpty
                ? .note(String(localized: "No workouts in this range. Pick a longer one."))
                : .note(String(localized: "Your line draws from the second workout."))
        }
        guard let text = best.changeText(last.value - first.value, scale: scale) else {
            return .note("Flat \(Self.since(first.date))")
        }
        let up = last.value > first.value
        return .change(up ? String(text.dropFirst()) : text, up: up, since: Self.since(first.date))
    }
}
