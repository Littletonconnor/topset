import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One month of History: its days on a sky with their count, every workout under it, and the sheet each
/// opens. A day with several workouts asks which.
/// Its query is fixed to the month, so moving months makes a new view with a
/// new query.
struct MonthView: View {
    let grid: MonthGrid
    /// No workout finished yet, ever: the month says what will show here.
    let isNew: Bool
    /// Where the page is on the screen, and what the tab bar covers of it.
    let place: SkyPlace
    let bottom: CGFloat
    /// The month's name went under the bar, or came back.
    let onScrolled: (Bool) -> Void
    let onAgain: (Workout) -> Void
    /// A past workout's share card and Edit sets.
    let links: PastWorkoutLinks

    @Query private var workouts: [Workout]
    /// Workouts within a week of today, for "2 this week" on this month.
    @Query private var nearby: [Workout]
    /// Every program, for the days their weeks changed this month.
    @Query private var programs: [Store.Program]
    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    /// The workout whose sheet is open.
    @State private var opened: PastWorkoutSheet.Opened?
    /// A tapped day's workouts, when it has more than one to pick from.
    @State private var choosing: [Workout] = []
    /// The workout Do this again picked, started once its sheet has closed.
    @State private var again: Workout?
    /// Workouts finished on each day of the month, rebuilt when they change.
    @State private var trained: [String: Int] = [:]
    /// Rest, moved and lighter days this month, rebuilt when a program's changes do.
    @State private var offDays = OffDays(in: DateInterval())
    /// Days the running program plans from today to the month's end.
    @State private var planned: Set<String> = []
    /// "9 days", "2 this week", counted when the workouts change.
    @State private var summary: MonthSummary
    /// The month's list and its new bests, read off the main actor.
    @State private var read = TrainedMonth()
    /// The list under the sky, put in order when the month is read or its changed days are.
    @State private var entries: [MonthEntry] = []
    /// This is a December and its year has workouts in another month too, so the year has a recap of its own.
    @State private var hasYear = false
    /// The lifter's first four weeks ended in this month, so it keeps the page about them.
    @State private var hasFirstMonth = false

    init(
        month: Date, isNew: Bool, place: SkyPlace, bottom: CGFloat, onScrolled: @escaping (Bool) -> Void,
        onAgain: @escaping (Workout) -> Void, links: PastWorkoutLinks
    ) {
        grid = MonthGrid(month: month)
        self.isNew = isNew
        self.place = place
        self.bottom = bottom
        self.onScrolled = onScrolled
        _summary = State(initialValue: MonthSummary(trained: 0, when: .past(before: 0, month: "")))
        self.onAgain = onAgain
        self.links = links
        _workouts = Query(WorkoutQuery.completed(in: grid.interval))
        _nearby = Query(WorkoutQuery.completed(in: HistoryCounts.reach(now: .now)))
    }

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        SkyScroll(place: place, bottom: bottom, light: light, onScrolled: onScrolled) { place in
            MonthSky(
                calendar: MonthCalendar(
                    grid: grid, trained: trained, bests: Set(read.bests.keys).intersection(trained.keys),
                    rested: offDays.restKeys, planned: planned, light: light
                ) { cell in
                    if let key = cell.key { open(dayKey: key) }
                }, summary: summary, lift: read.rows.first?.exerciseID ?? "back-squat", place: place
            )
            .confirmationDialog(
                Text(choosing.first?.startedAt ?? .now, format: .dateTime.weekday(.wide).month(.wide).day()),
                isPresented: Binding(get: { !choosing.isEmpty }, set: { if !$0 { choosing = [] } }),
                titleVisibility: .visible
            ) {
                ForEach(choosing) { workout in
                    Button(MonthEntry.choice(workout.name, at: workout.startedAt, among: choosing.map(\.name))) {
                        open(workout)
                    }
                }
            }
        } rest: {
            if !workouts.isEmpty, grid.interval.end <= .now {
                RecapRow(period: .month(of: grid.interval.start))
                if hasYear { RecapRow(period: .year(of: grid.interval.start)) }
            }
            if hasFirstMonth {
                RecapRow(title: FirstMonthText.title, route: FirstMonthScreen.Route())
            }
            list
        }
        .task(id: workouts.map { "\($0.id):\($0.rev)" }) {
            read = await TrainedMonthReader(modelContainer: context.container).month(grid.interval)
            entries = MonthEntry.list(read.rows, offDays.rows)
        }
        .sheet(item: $opened, onDismiss: startAgain) { workout in
            // The system's sheet, rising from the bottom. A zoom out of a
            // day's small disc into a part-height sheet warps the sheet on
            // the way in and leaves the disc floating on the way out.
            PastWorkoutSheet(workout, links: links) { again = $0 }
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

    /// Every workout of the month, newest first, with the planned days that were changed among them.
    @ViewBuilder private var list: some View {
        if !entries.isEmpty {
            VStack(spacing: 0) {
                ForEach(entries) { entry in
                    if entry.id != entries.first?.id { Divider().padding(.leading, MonthRow.inset) }
                    if case .workout(let row) = entry {
                        Button {
                            opened = .init(id: row.id, key: row.key, date: row.date)
                        } label: {
                            MonthRow(entry)
                        }
                        .buttonStyle(.plain)
                    } else {
                        MonthRow(entry)
                    }
                }
            }
            .cardSurface()
        }
    }

}

extension MonthView {
    /// A tapped day opens its workout, or asks which when it has several.
    private func open(dayKey: String) {
        let done = workouts.filter { $0.localDate == dayKey }.sorted { $0.startedAt < $1.startedAt }
        if done.count == 1 { open(done[0]) } else { choosing = done }
    }

    private func open(_ workout: Workout) {
        opened = .init(id: workout.id, key: workout.localDate, date: workout.startedAt)
    }

    /// Changes whenever a program's dated changes do.
    private var overridesKey: [String] {
        programs.flatMap { program in program.overrides.filter(\.isActive).map(\.id) }.sorted()
    }

    /// Changes when a program starts, stops, moves its first day or gets a new version.
    private var programsKey: [String] {
        programs.map { "\($0.id):\($0.status.rawValue):\($0.startedOn):\($0.current?.number ?? 0)" }.sorted()
    }

    /// Counts the month's days and what they are measured against, so drawing only reads.
    private func recount() {
        summary = MonthSummary(trained: trained.count, when: when())
    }

    private func when() -> MonthSummary.When {
        let month = grid.interval
        if month.contains(.now) {
            let program = ProgramBook(context: context).activeProgram()?.calendar
            let week = HistoryCounts.week(nearby.map(\.startedAt), now: .now, program: program)
            return .now(week: week, isNew: isNew)
        }
        if month.start > .now {
            let weekly = ProgramBook(context: context).activeProgram()?.current?.plan.days.count ?? 0
            return .ahead(planned: planned.count, weekly: weekly)
        }
        let before = HistoryMonths.start(of: month.start.addingTimeInterval(-86_400))
        let days =
            Diagnostics.attempt {
                try context.fetch(WorkoutQuery.completed(in: DateInterval(start: before, end: month.start)))
            } ?? []
        return .past(before: Set(days.map(\.localDate)).count, month: before.formatted(.dateTime.month(.wide)))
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
        entries = MonthEntry.list(read.rows, offDays.rows)
    }

    /// Starts the workout Do this again picked. Only once the sheet has
    /// closed: the live workout covers the screen, which it can't do over it.
    private func startAgain() {
        guard let workout = again else { return }
        again = nil
        onAgain(workout)
    }

    /// Debug builds launched with `-TopsetScreen history-day` open the latest workout.
    private func openTour() {
        guard ScreenTour.page(in: "history") == "day", grid.interval.contains(.now), opened == nil,
            let latest = workouts.first
        else { return }
        open(latest)
    }
}
