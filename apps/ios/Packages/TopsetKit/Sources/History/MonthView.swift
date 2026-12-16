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

        /// The zoom between a day's disc and its sheet.
        static func zoomID(_ key: String) -> String { "history-day-\(key)" }
    }

    let grid: MonthGrid
    /// No workout finished yet, ever: the month says what will show here.
    let isNew: Bool
    let onMove: (Int) -> Void
    let onAgain: (Workout) -> Void

    @Query private var workouts: [Workout]
    /// Every program, for the days their weeks changed this month.
    @Query private var programs: [Store.Program]
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var day: Day?
    /// The workout Do this again picked, started once the day sheet has closed.
    @State private var again: Workout?
    /// Workouts finished on each day of the month, rebuilt when they change.
    @State private var trained: [String: Int] = [:]
    /// Rest, moved and lighter days this month, rebuilt when a program's changes do.
    @State private var offDays = OffDays(in: DateInterval())

    init(month: Date, isNew: Bool, onMove: @escaping (Int) -> Void, onAgain: @escaping (Workout) -> Void) {
        grid = MonthGrid(month: month)
        self.isNew = isNew
        self.onMove = onMove
        self.onAgain = onAgain
        _workouts = Query(WorkoutQuery.completed(in: grid.interval))
    }

    var body: some View {
        VStack(spacing: Space.s4) {
            MonthCalendar(grid: grid, trained: trained, rested: offDays.restKeys, onMove: onMove) { cell in
                if let key = cell.key, let date = cell.date { day = Day(key: key, date: date) }
            }
            footer
            if !offDays.rows.isEmpty { OffDaysCard(rows: offDays.rows) }
        }
        .sheet(item: $day, onDismiss: startAgain) { day in
            DaySheet(key: day.key, date: day.date) { again = $0 }
                .zoomFrom(reduceMotion ? nil : Day.zoomID(day.key))
        }
        .onChange(of: workouts.map(\.id), initial: true) {
            trained = workouts.reduce(into: [:]) { counts, workout in counts[workout.localDate, default: 0] += 1 }
        }
        .onChange(of: overridesKey, initial: true) { findOffDays() }
        .onAppear(perform: openTour)
    }

    /// Changes whenever a program's dated changes do.
    private var overridesKey: [String] {
        programs.flatMap { program in program.overrides.filter(\.isActive).map(\.id) }.sorted()
    }

    private func findOffDays() {
        let book = ProgramBook(context: context)
        let changes = programs.flatMap { program in
            book.datedChanges(in: program, from: grid.interval.start, to: grid.interval.end)
        }
        offDays = OffDays(changes, in: grid.interval)
    }

    /// Starts the workout Do this again picked. Only once the sheet has
    /// closed: the live workout covers the screen, which it can't do over it.
    private func startAgain() {
        guard let workout = again else { return }
        again = nil
        onAgain(workout)
    }

    /// Nothing under a month with workouts. A new lifter reads what will
    /// show here; a month with none says so in one line.
    @ViewBuilder
    private var footer: some View {
        if isNew {
            VStack(spacing: Space.s1) {
                Text("Nothing logged yet").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text("Workouts you finish show on this calendar.")
                    .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, Space.s2)
        } else if workouts.isEmpty {
            Text("No workouts in \(grid.interval.start.formatted(.dateTime.month(.wide)))")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .padding(.top, Space.s2)
        }
    }

    /// Debug builds launched with `-TopsetScreen history-day` open the latest day.
    private func openTour() {
        guard ScreenTour.page(in: "history") == "day", day == nil, let latest = workouts.first else { return }
        day = Day(key: latest.localDate, date: latest.startedAt)
    }
}
