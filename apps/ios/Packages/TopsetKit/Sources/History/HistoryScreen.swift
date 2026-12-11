import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The History tab: a month calendar of finished workouts, the month's
/// figures, and every workout in it. Tap one for the full record; long-press
/// to delete it.
public struct HistoryScreen: View {
    @State private var month = Date.now
    private let calendar = Calendar.current

    public init() {}

    public var body: some View {
        NavigationStack {
            MonthView(month: month, onMove: move)
                .id(calendar.dateInterval(of: .month, for: month)?.start)
                .background(Palette.bg)
                .navigationTitle("History")
                .navigationDestination(for: Workout.self) { WorkoutDetailScreen(workout: $0) }
                .navigationDestination(for: ExerciseScreen.Route.self) { ExerciseScreen(exerciseID: $0.exerciseID) }
        }
    }

    private func move(_ months: Int) {
        month = calendar.date(byAdding: .month, value: months, to: month) ?? month
    }
}

#Preview {
    HistoryScreen()
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
