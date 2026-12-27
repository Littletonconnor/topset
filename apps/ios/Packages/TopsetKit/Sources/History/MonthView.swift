import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One month of History: the calendar with its count, and the day sheet a
/// trained day opens.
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
    /// No workout finished yet, ever: the month says what will show here.
    let isNew: Bool
    /// A month before this one to move to.
    let hasEarlier: Bool
    /// A month after this one to move to.
    let hasLater: Bool
    let onMove: (Int) -> Void
    let onAgain: (Workout) -> Void
    /// A past workout's share card and Edit sets.
    let links: PastWorkoutLinks

    @Query private var workouts: [Workout]
    /// Workouts within a week of today, for "2 this week" on this month.
    @Query private var nearby: [Workout]
    /// Every program, for the days their weeks changed this month.
    @Query private var programs: [Store.Program]
    @Environment(\.modelContext) private var context
    @State private var day: Day?
    /// The workout Do this again picked, started once the day sheet has closed.
    @State private var again: Workout?
    /// Workouts finished on each day of the month, rebuilt when they change.
    @State private var trained: [String: Int] = [:]
    /// Rest, moved and lighter days this month, rebuilt when a program's changes do.
    @State private var offDays = OffDays(in: DateInterval())
    /// Days the running program plans from today to the month's end.
    @State private var planned: Set<String> = []
    /// "9 days this month · 2 this week", counted when the workouts change.
    @State private var summary: MonthSummary?
    /// This is a December and its year has workouts in another month too, so the year has a recap of its own.
    @State private var hasYear = false
    /// The lifter's first four weeks ended in this month, so it keeps the page about them.
    @State private var hasFirstMonth = false

    init(
        month: Date, isNew: Bool, hasEarlier: Bool, hasLater: Bool, onMove: @escaping (Int) -> Void,
        onAgain: @escaping (Workout) -> Void, links: PastWorkoutLinks
    ) {
        grid = MonthGrid(month: month)
        self.isNew = isNew
        self.hasEarlier = hasEarlier
        self.hasLater = hasLater
        self.onMove = onMove
        self.onAgain = onAgain
        self.links = links
        _workouts = Query(WorkoutQuery.completed(in: grid.interval))
        _nearby = Query(WorkoutQuery.completed(in: HistoryCounts.reach(now: .now)))
    }

    var body: some View {
        VStack(spacing: Space.s4) {
            MonthCalendar(
                grid: grid, trained: trained, rested: offDays.restKeys, planned: planned, summary: summary,
                hasEarlier: hasEarlier, hasLater: hasLater, onMove: onMove
            ) { cell in
                if let key = cell.key, let date = cell.date { day = Day(key: key, date: date) }
            }
            footer
            if !workouts.isEmpty, grid.interval.end <= .now {
                RecapRow(period: .month(of: grid.interval.start))
                if hasYear { RecapRow(period: .year(of: grid.interval.start)) }
            }
            if hasFirstMonth {
                RecapRow(title: FirstMonthText.title, route: FirstMonthScreen.Route())
            }
            if !offDays.rows.isEmpty { OffDaysCard(rows: offDays.rows) }
        }
        .sheet(item: $day, onDismiss: startAgain) { day in
            // The system's sheet, rising from the bottom. A zoom out of a
            // day's small disc into a part-height sheet warps the sheet on
            // the way in and leaves the disc floating on the way out.
            DaySheet(key: day.key, date: day.date, links: links) { again = $0 }
        }
        .onChange(of: workouts.map(\.id), initial: true) {
            trained = workouts.reduce(into: [:]) { counts, workout in counts[workout.localDate, default: 0] += 1 }
            recount()
            hasYear = findYear()
            hasFirstMonth = findFirstMonth()
        }
        .onChange(of: nearby.map(\.id)) { recount() }
        .onChange(of: overridesKey, initial: true) { findOffDays() }
        .onChange(of: programsKey, initial: true) {
            findPlanned()
            recount()
        }
        .onAppear(perform: openTour)
    }

    /// Changes whenever a program's dated changes do.
    private var overridesKey: [String] {
        programs.flatMap { program in program.overrides.filter(\.isActive).map(\.id) }.sorted()
    }

    /// Changes when a program starts, stops, moves its first day or gets a new version.
    private var programsKey: [String] {
        programs.map { "\($0.id):\($0.status.rawValue):\($0.startedOn):\($0.current?.number ?? 0)" }.sorted()
    }

    /// Counts the month's days and this week's, so drawing only reads.
    /// Nil while the month has no workouts.
    private func recount() {
        guard !trained.isEmpty else {
            summary = nil
            return
        }
        var week: Int?
        if grid.interval.contains(.now) {
            let program = ProgramBook(context: context).activeProgram()?.calendar
            week = HistoryCounts.week(nearby.map(\.startedAt), now: .now, program: program)
        }
        summary = MonthSummary(days: trained.count, week: week, month: grid.interval.start)
    }

    /// Whether December's year was trained in another month: one count, only on a December with workouts.
    private func findYear() -> Bool {
        let month = grid.interval.start
        guard !workouts.isEmpty, Calendar.iso.component(.month, from: month) == 12 else { return false }
        let earlier = DateInterval(start: RecapPeriod.year(of: month).start, end: month)
        return (Diagnostics.attempt { try context.fetchCount(WorkoutQuery.completed(in: earlier)) } ?? 0) > 0
    }

    /// Whether the lifter's first month ended in this one.
    private func findFirstMonth() -> Bool {
        guard !workouts.isEmpty, let span = FirstMonth.span(in: context),
            span.hasOpened(on: LocalDate.string(for: .now)), let last = LocalDate.date(from: span.through)
        else { return false }
        return grid.interval.contains(last)
    }

    /// The running program's days from today to the month's end; none for a
    /// month gone by, which shows only what was lifted.
    private func findPlanned() {
        let today = Calendar.iso.startOfDay(for: .now)
        guard let program = ProgramBook(context: context).activeProgram(), grid.interval.end > today else {
            planned = []
            return
        }
        let days = grid.cells.compactMap(\.date).filter { $0 >= today }
        planned = Set(program.plannedDates(days).map { LocalDate.string(for: $0) })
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

    /// Nothing under a month with workouts, or one still ahead. A new lifter
    /// reads what will show here; a month with none says so in one line.
    @ViewBuilder
    private var footer: some View {
        if isNew, grid.interval.contains(.now) {
            VStack(spacing: Space.s1) {
                Text("Nothing logged yet").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text("Workouts you finish show on this calendar.")
                    .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, Space.s2)
        } else if workouts.isEmpty, grid.interval.start <= .now {
            Text("No workouts in \(grid.interval.start.formatted(.dateTime.month(.wide)))")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .padding(.top, Space.s2)
        }
    }

    /// Debug builds launched with `-TopsetScreen history-day` open the latest day.
    private func openTour() {
        guard ScreenTour.page(in: "history") == "day", grid.interval.contains(.now), day == nil,
            let latest = workouts.first
        else { return }
        day = Day(key: latest.localDate, date: latest.startedAt)
    }
}
