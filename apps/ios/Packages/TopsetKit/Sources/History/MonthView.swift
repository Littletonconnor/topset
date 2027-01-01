import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One month of History: its days on a sky with their count, every workout under it, and the sheet each
/// opens. A tapped day leaves only its own in the list, until it is tapped again or closed.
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
    /// The month is the one on screen; a tapped day is let go once it isn't.
    let isShown: Bool
    /// The month's name went under the bar, or came back.
    let onScrolled: (Bool) -> Void
    let onAgain: (Workout) -> Void
    /// A past workout's share card and Edit sets.
    let links: PastWorkoutLinks
    /// Opens a week of the running program, from a planned day.
    let onWeek: (Int) -> Void

    @Query private var workouts: [Workout]
    /// What the month's count is measured against: the workouts within a week of today for "2 this week" on this month,
    /// or those of the month before one gone by.
    @Query private var beside: [Workout]
    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    /// The workout whose sheet is open.
    @State private var opened: PastWorkoutSheet.Opened?
    /// The day tapped, whose workouts the list shows.
    @State private var chosen: ChosenDay?
    /// The workout Do this again picked, started once its sheet has closed.
    @State private var again: Workout?
    /// The month's list and its new bests, read off the main actor.
    @State private var read = TrainedMonth()
    /// What its days show.
    @State private var days = MonthDays()

    init(
        month: Date, isNew: Bool, plan: HistoryPlan, place: SkyPlace, bottom: CGFloat, isShown: Bool,
        onScrolled: @escaping (Bool) -> Void, onAgain: @escaping (Workout) -> Void, links: PastWorkoutLinks,
        onWeek: @escaping (Int) -> Void
    ) {
        grid = MonthGrid(month: month)
        self.isNew = isNew
        self.plan = plan
        self.place = place
        self.bottom = bottom
        self.onScrolled = onScrolled
        self.onAgain = onAgain
        self.links = links
        self.isShown = isShown
        self.onWeek = onWeek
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
                    rested: days.off.restKeys, planned: days.planned, chosen: chosen?.key, light: light,
                    onSelect: choose),
                summary: MonthSummary(trained: days.trained.count, when: days.when),
                lift: read.rows.first?.exerciseID ?? "back-squat", place: place, chosen: chosen,
                onClose: { chosen = nil })
        } rest: {
            if let chosen {
                list(on: chosen)
            } else {
                month
            }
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
        .cue(.selection, trigger: chosen)
        .onChange(of: isShown) { _, isShown in if !isShown { chosen = nil } }
        .onAppear(perform: openTour)
    }

    /// The whole month's: its recaps, then everything in it.
    @ViewBuilder private var month: some View {
        if !workouts.isEmpty, grid.interval.end <= .now {
            RecapRow(period: .month(of: grid.interval.start))
            if read.hasYear { RecapRow(period: .year(of: grid.interval.start)) }
        }
        if read.hasFirstMonth {
            RecapRow(title: FirstMonthText.title, route: FirstMonthScreen.Route())
        }
        list(MonthEntry.list(read.rows, days.off.rows))
    }

    /// A tapped day's, and a few words for one with nothing on it.
    @ViewBuilder
    private func list(on day: ChosenDay) -> some View {
        let isPlanned = days.planned.contains(day.key)
        let entries = day.entries(read.rows, days.off.rows, planned: isPlanned ? plan.rows(on: day.date) : [])
        list(entries, isOnItsDay: true)
        if entries.isEmpty, days.trained[day.key] == nil {
            Text(verbatim: day.nothing()).font(.topsetBody).foregroundStyle(Palette.ink2)
                .padding(Space.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardSurface()
        }
    }

    /// Workouts, newest first, with the planned days that were changed among them.
    @ViewBuilder
    private func list(_ entries: [MonthEntry], isOnItsDay: Bool = false) -> some View {
        if !entries.isEmpty {
            // Lazy: a month slides in without waiting for the rows below the screen.
            LazyVStack(spacing: 0) {
                ForEach(entries) { entry in
                    if entry.id != entries.first?.id { Divider().padding(.leading, MonthRow.inset) }
                    row(entry, isOnItsDay: isOnItsDay)
                }
            }
            .cardSurface()
        }
    }

    @ViewBuilder
    private func row(_ entry: MonthEntry, isOnItsDay: Bool) -> some View {
        let words = MonthRow(entry, isOnItsDay: isOnItsDay)
        switch entry {
        case .workout(let row):
            Button {
                opened = .init(id: row.id, key: row.key, date: row.date)
            } label: {
                words
            }
            .buttonStyle(.plain)
        case .planned(let row):
            Button {
                onWeek(row.week)
            } label: {
                words
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens that week of your program")
        case .change: words
        }
    }
}

extension MonthView {
    /// A tapped day keeps the list to itself; the same day again gives the month back.
    private func choose(_ cell: MonthGrid.Cell) {
        guard let key = cell.key, let date = cell.date else { return }
        chosen = chosen?.key == key ? nil : ChosenDay(key: key, date: date)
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
