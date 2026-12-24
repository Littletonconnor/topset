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
        guideRow
        allSessionsRow
    }

    /// All N workouts, a row at the end of the page.
    private var allSessionsRow: some View {
        Button {
            showsSessions = true
        } label: {
            HStack {
                Text(verbatim: "All \(rows.count) \(rows.count == 1 ? "workout" : "workouts")").foregroundStyle(.tint)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .font(.topsetBody)
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}
