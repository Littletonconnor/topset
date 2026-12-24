import DesignSystem
import Store
import SwiftUI

/// A lift's page: how the weight has moved and how often you do it, on one
/// chart, then what to do next time, how to do it, and every workout.
extension ExerciseScreen {
    @ViewBuilder var liftPage: some View {
        if let dots {
            LiftDotsCard(period: $period, periods: periods, lift: dots, selected: $selectedDot)
        }
        NextTimeCard(next: nextTime, last: lastTime)
        GuideRow(exerciseID: exerciseID)
        allSessionsRow
    }

    /// All N workouts, a row at the end of the page.
    private var allSessionsRow: some View {
        AllRow(label: "All \(rows.count) \(rows.count == 1 ? "workout" : "workouts")") { showsSessions = true }
            .cardSurface()
    }
}
