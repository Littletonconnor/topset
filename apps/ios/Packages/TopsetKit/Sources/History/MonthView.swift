import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One month of History: the calendar, and the day sheet a trained day opens.
/// Its query is fixed to the month, so moving months makes a new view with a
/// new query.
struct MonthView: View {
    /// A day that was tapped, for the sheet.
    struct Day: Identifiable, Hashable {
        let key: String
        let date: Date
        var id: String { key }
    }

    let grid: MonthGrid
    let onMove: (Int) -> Void

    @Query private var workouts: [Workout]
    @State private var day: Day?
    /// Workouts finished on each day of the month, rebuilt when they change.
    @State private var trained: [String: Int] = [:]

    init(month: Date, onMove: @escaping (Int) -> Void) {
        grid = MonthGrid(month: month)
        self.onMove = onMove
        _workouts = Query(WorkoutQuery.completed(in: grid.interval))
    }

    var body: some View {
        VStack(spacing: Space.s4) {
            MonthCalendar(grid: grid, trained: trained, onMove: onMove) { cell in
                if let key = cell.key, let date = cell.date { day = Day(key: key, date: date) }
            }
            footer
        }
        .sheet(item: $day) { day in
            DaySheet(key: day.key, date: day.date)
        }
        .onChange(of: workouts.map(\.id), initial: true) {
            trained = workouts.reduce(into: [:]) { counts, workout in counts[workout.localDate, default: 0] += 1 }
        }
        .onAppear(perform: openTour)
    }

    @ViewBuilder
    private var footer: some View {
        if !workouts.isEmpty {
            Text("Tap a day to see what you lifted.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink3)
                .frame(maxWidth: .infinity)
        } else if grid.interval.contains(.now) {
            ContentUnavailableView {
                Label("Nothing logged this month", systemImage: "calendar")
            } description: {
                Text("Every workout you finish lands on this calendar. Tap a day to see its lifts.")
            }
        } else {
            Text("No workouts in \(grid.interval.start.formatted(.dateTime.month(.wide)))")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink2)
                .frame(maxWidth: .infinity)
                .padding(.top, Space.s4)
        }
    }

    /// Debug builds launched with `-TopsetScreen history-day` open the latest day.
    private func openTour() {
        guard ScreenTour.page(in: "history") == "day", day == nil, let latest = workouts.first else { return }
        day = Day(key: latest.localDate, date: latest.startedAt)
    }
}
