import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A lift without an estimated max: its heaviest set, or the most reps where
/// no weight is logged, so "am I getting stronger?" has an answer on every page.
extension ExerciseScreen {
    func climbChart(_ kind: ExerciseHistory.Climb.Kind) -> some View {
        let points = (figures.climb?.points ?? []).map { point in
            TrendChart.Point(
                id: point.date.formatted(.iso8601), date: point.date,
                value: kind == .reps ? point.value : WeightUnit.current.fromPounds(point.value))
        }
        let unit = kind == .reps ? String(localized: "reps") : WeightUnit.current.symbol
        let title = kind == .reps ? String(localized: "Most reps") : String(localized: "Top set")
        let when = selected.map { $0.date.formatted(.dateTime.month(.abbreviated).day()) } ?? period.words
        return ChartCard(
            period: $period, periods: periods, label: "\(title) · \(when)",
            value: (selected ?? points.last).map { decimalText($0.value) } ?? "\u{2013}", unit: unit,
            detail: selected == nil ? Self.climbDetail(points, kind: kind) : .empty
        ) {
            if points.count >= 2 {
                TrendChart(
                    points: points, gaps: figures.gaps, axis: { decimalText($0.rounded()) },
                    audio: .init(title: title, measure: title, unit: unit), selected: $selected)
            }
        }
    }

    /// "↑ 10 lb since Dec 3", "1 rep lower since Dec 3", or "Flat since Dec 3".
    static func climbDetail(_ points: [TrendChart.Point], kind: ExerciseHistory.Climb.Kind) -> ChartDetail {
        guard points.count > 1, let first = points.first, let last = points.last else {
            return .note(String(localized: "Your line draws from the second workout."))
        }
        let change = last.value - first.value
        guard abs(change) >= 0.01 else { return .note("Flat \(since(first.date))") }
        let word = kind == .topSet ? WeightUnit.current.symbol : abs(change) == 1 ? "rep" : "reps"
        let size = "\(decimalText(abs(change))) \(word)"
        return change > 0
            ? .change(size, up: true, since: since(first.date))
            : .change("\(size) lower", up: false, since: since(first.date))
    }
}
