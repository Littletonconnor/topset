import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The History tab: workouts this week, month and year, then a month
/// calendar. Tap a trained day for what you lifted; tap a lift for its history.
public struct HistoryScreen: View {
    @State private var month = Date.now
    private let calendar = Calendar.current
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void

    public init(onAgain: @escaping (Workout) -> Void = { _ in }) {
        self.onAgain = onAgain
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.s5) {
                    CountsCard()
                    MonthView(month: month, onMove: move, onAgain: onAgain)
                        .id(calendar.dateInterval(of: .month, for: month)?.start)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle("History")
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
