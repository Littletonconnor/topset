import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One month of History: its days on a sky with their count, every workout under it, and the sheet each
/// opens. A day with several workouts asks which.
/// Its queries are fixed to the month, so moving months makes a new view with new ones. They are all a month reads on
/// the main thread, since it is drawn as it slides in; the rest comes from the calendar or `TrainedMonthReader`.
struct MonthView: View {
    let grid: MonthGrid
    /// No workout finished yet, ever: the month says what will show here.
    let isNew: Bool
    /// What the programs plan and changed, read once for every month.
    let plan: HistoryPlan
    /// Where the page is on the screen, and what the tab bar covers of it.
    let place: SkyPlace
    let bottom: CGFloat
    /// The month's name went under the bar, or came back.
    let onScrolled: (Bool) -> Void
    let onAgain: (Workout) -> Void
    /// A past workout's share card and Edit sets.
    let links: PastWorkoutLinks

    @Query private var workouts: [Workout]
    /// What the month's count is measured against: the workouts within a week of today for "2 this week" on this month,
    /// or those of the month before one gone by.
    @Query private var beside: [Workout]
    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    /// The workout whose sheet is open.
    @State private var opened: PastWorkoutSheet.Opened?
    /// A tapped day's workouts, when it has more than one to pick from.
    @State private var choosing: [Workout] = []
    /// The workout Do this again picked, started once its sheet has closed.
    @State private var again: Workout?
    /// The month's list and its new bests, read off the main actor.
    @State private var read = TrainedMonth()
    /// What its days show.
    @State private var days = MonthDays()

    init(
        month: Date, isNew: Bool, plan: HistoryPlan, place: SkyPlace, bottom: CGFloat,
        onScrolled: @escaping (Bool) -> Void, onAgain: @escaping (Workout) -> Void, links: PastWorkoutLinks
    ) {
        grid = MonthGrid(month: month)
        self.isNew = isNew
        self.plan = plan
        self.place = place
        self.bottom = bottom
        self.onScrolled = onScrolled
        self.onAgain = onAgain
        self.links = links
        _workouts = Query(WorkoutQuery.completed(in: grid.interval))
        let start = grid.interval.start
        let around =
            grid.interval.contains(.now)
            ? HistoryCounts.reach(now: .now) : DateInterval(start: HistoryMonths.before(start), end: start)
        _beside = Query(WorkoutQuery.completed(in: around))
    }

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        SkyScroll(place: place, bottom: bottom, light: light, onScrolled: onScrolled) { place in
            MonthSky(
                calendar: MonthCalendar(
                    grid: grid, trained: days.trained,
                    bests: Set(read.bests.keys).intersection(days.trained.keys),
                    rested: days.off.restKeys, planned: days.planned, light: light
                ) { cell in
                    if let key = cell.key { open(dayKey: key) }
                }, summary: MonthSummary(trained: days.trained.count, when: days.when),
                lift: read.rows.first?.exerciseID ?? "back-squat", place: place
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
                if read.hasYear { RecapRow(period: .year(of: grid.interval.start)) }
            }
            if read.hasFirstMonth {
                RecapRow(title: FirstMonthText.title, route: FirstMonthScreen.Route())
            }
            list(MonthEntry.list(read.rows, days.off.rows))
        }
        .onChange(of: daysKey, initial: true) { days = countDays() }
        .task(id: workouts.map { "\($0.id):\($0.rev)" }) {
            read = await TrainedMonthReader(modelContainer: context.container).month(grid.interval)
        }
        .sheet(item: $opened, onDismiss: startAgain) { workout in
            // The system's sheet, rising from the bottom. A zoom out of a
            // day's small disc into a part-height sheet warps the sheet on
            // the way in and leaves the disc floating on the way out.
            PastWorkoutSheet(workout, links: links) { again = $0 }
        }
        .onAppear(perform: openTour)
    }

    /// Every workout of the month, newest first, with the planned days that were changed among them.
    @ViewBuilder
    private func list(_ entries: [MonthEntry]) -> some View {
        if !entries.isEmpty {
            // Lazy: a month slides in without waiting for the rows below the screen.
            LazyVStack(spacing: 0) {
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

    /// Changes when a workout is finished, removed or moved to another day, when a program does, and at midnight.
    private var daysKey: [String] {
        (workouts + beside).map { "\($0.id):\($0.localDate)" } + plan.key + [LocalDate.string(for: .now), "\(isNew)"]
    }

    private func countDays() -> MonthDays {
        let trained = workouts.reduce(into: [String: Int]()) { counts, workout in
            counts[workout.localDate, default: 0] += 1
        }
        let planned = plan.planned(in: grid, now: .now)
        return MonthDays(
            trained: trained, off: OffDays(plan.changes, in: grid.interval), planned: planned,
            when: when(planned: planned.count))
    }

    /// What the month's days are measured against. It reads only what the month already holds.
    private func when(planned: Int) -> MonthSummary.When {
        let month = grid.interval
        if month.contains(.now) {
            return .now(
                week: HistoryCounts.week(beside.map(\.startedAt), now: .now, program: plan.calendar), isNew: isNew)
        }
        if month.start > .now { return .ahead(planned: planned, weekly: plan.days.count) }
        return .past(
            before: Set(beside.map(\.localDate)).count,
            month: HistoryMonths.before(month.start).formatted(.dateTime.month(.wide)))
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
