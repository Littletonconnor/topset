import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One lift's page, the one every way into a lift lands on: the History
/// tab's Lifts list, a lift on a day, or a lift's History pill in a workout.
/// A lift opens on one chart that answers how its weight has moved and how
/// often it is done, then next time and every session.
/// A hold or carry charts its own best over two tabs instead, and a bike,
/// rower, class or swim has a page of its own, `CardioKindScreen`. The figures load off the main thread; the screen
/// draws at once.
public struct ExerciseScreen: View {
    /// A link to this screen from a list: `NavigationLink(value: ExerciseScreen.Route(id))`.
    public struct Route: Hashable, Sendable {
        public let exerciseID: String
        /// The local day it was opened from, "2026-12-11": the chart starts on that session.
        public let day: String?
        public init(_ exerciseID: String, day: String? = nil) {
            self.exerciseID = exerciseID
            self.day = day
        }
    }

    /// A hold's or carry's tabs.
    enum Tab: Hashable {
        case measure, sets
    }

    let exerciseID: String
    let day: String?

    @Environment(\.modelContext) var context
    /// The friend whose lift is shown in place of the lifter's own.
    @State var friendID: String?
    /// The lifter and the friends who train this lift.
    @State var people = LiftPeople()
    /// How reading friends' workouts from the server went.
    @State var friendsOutcome = FriendLiftsRead.reading
    @State var friendsAttempt = 0
    @State var history: ExerciseHistory?
    /// The lift's chart for the range, built off the main actor.
    @State var dots: LiftDots?
    /// The workout the lift's chart is touched on, or the day the page was opened from.
    @State var selectedDot: LiftDots.Dot?
    @State var period: Period = .year
    @State var tab: Tab = .measure
    /// The session a hold's or carry's chart is touched on.
    @State var selected: TrendChart.Point?
    /// Every session as a row, worked out once on load.
    @State var rows: [SessionRows.Row] = []
    @State var records = LiftRecords(ExerciseHistory(sessions: []))
    @State var weekSets = WeekSets([], since: .distantPast)
    /// The note pinned to this exercise ("Seat 4, pin 6"), shown under its name.
    @State var pinned: String?
    /// How sure Topset is of the lift: "Finding its weight" while it learns.
    @State var calibration: Calibration?
    /// The latest workout with it.
    @State var lastTime: LastTime?
    /// What the progression rule has you do next time.
    @State var nextTime: (target: String, because: String)?
    @State var showsSessions = false
    @State var showsWeeks = false
    /// This week's finished workouts, for Your muscles this week.
    @Query var thisWeek: [Workout]

    public init(exerciseID: String, day: String? = nil, friendID: String? = nil) {
        self.exerciseID = exerciseID
        self.day = day
        _friendID = State(initialValue: friendID)
        let week = Calendar.iso.dateInterval(of: .weekOfYear, for: .now) ?? DateInterval(start: .now, duration: 0)
        _thisWeek = Query(WorkoutQuery.completed(in: week))
    }

    public var body: some View {
        // Every run and walk leads to Cardio: distance by week, not a lift's charts.
        if RunExercises.isRun(exerciseID) || RunExercises.isWalk(exerciseID) {
            CardioScreen()
        } else if CardioExercises.isCardio(exerciseID) {
            CardioKindScreen(exerciseID: exerciseID, day: day)
        } else {
            liftBody
        }
    }

    private var liftBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                header
                LiftPeopleRow(people: people, friendID: $friendID)
                if let history {
                    if friendID != nil {
                        if let friend { friendPage(friend, history: history) }
                    } else if history.sessions.isEmpty {
                        NextTimeCard(next: nextTime, last: nil)
                        firstTime
                    } else if measureBest == nil {
                        liftPage
                    } else {
                        GuideRow(exerciseID: exerciseID)
                        NextTimeCard(next: nextTime, last: lastTime)
                        Picker("Chart", selection: $tab) {
                            ForEach(tabs, id: \.self) { Text(verbatim: title(of: $0)).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        page(history)
                    }
                }
            }
            // Full width from the first frame, before the history is read.
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(friendTitle ?? Catalog.name(exerciseID), after: 64)
        // A hard edge under the bar, so a section title never reads through the back button.
        .scrollEdgeEffectStyle(.hard, for: .top)
        .background(Palette.bg)
        .navigationDestination(isPresented: $showsSessions) {
            SessionsScreen(exerciseID: exerciseID, name: Catalog.name(exerciseID), rows: rows)
        }
        .navigationDestination(isPresented: $showsWeeks) {
            WeeksScreen(exerciseID: exerciseID, name: Catalog.name(exerciseID), weeks: weekSets.weeks.reversed())
        }
        .modifier(
            ReadsLiftPeople(
                exerciseID: exerciseID, people: $people, friendID: $friendID, outcome: $friendsOutcome,
                attempt: friendsAttempt)
        )
        .onChange(of: tab) { selected = nil }
        .task(id: exerciseID) { await load() }
        .task(id: period) {
            // Cancelled when the period changes again, so a slow window never lands late.
            guard let history else { return }
            let fresh = await chart(history, period)
            guard !Task.isCancelled else { return }
            dots = fresh
            weekSets = WeekSets(history.sessions, since: period.start())
            selected = nil
            selectedDot = nil
        }
    }

    private func load() async {
        let athlete = Profile(context: context).current()
        pinned = athlete?.pinnedNote(for: exerciseID)
        calibration = WorkoutLog(context: context).calibration(of: exerciseID)
        if let stats = ExerciseStatsQuery.stats(for: exerciseID, in: context) {
            let opening = ProgramBook(context: context).nextOpening(of: exerciseID)
            nextTime = NextTimeCard.target(stats, opening: opening).map { ($0, opening?.because ?? stats.because) }
        }
        let loaded = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
        if !Period.available(since: loaded.sessions.last?.date).contains(period) { period = .all }
        let asked = period
        var fresh = await chart(loaded, asked)
        // The period may have changed while this loaded; build that window instead.
        if asked != period { fresh = await chart(loaded, period) }
        guard !Task.isCancelled else { return }
        dots = fresh
        rows = SessionRows.rows(loaded, exerciseID: exerciseID)
        records = LiftRecords(loaded, tracking: exercise?.tracking ?? .weightReps)
        lastTime = LastTime(loaded, exerciseID: exerciseID)
        weekSets = WeekSets(loaded.sessions, since: period.start())
        if let day { selectedDot = fresh.dots.first { LocalDate.string(for: $0.date) == day } }
        history = loaded
    }

    private func chart(_ history: ExerciseHistory, _ period: Period) async -> LiftDots {
        await LiftDots.make(history, since: period.start(), bodyweight: exercise?.loadingType == .bodyweight)
    }

    /// The ranges worth offering for this lift.
    var periods: [Period] { Period.available(since: history?.sessions.last?.date) }

    var exercise: CatalogExercise? { Catalog.exercise(exerciseID) }
    var measureBest: MeasureBest? { exercise.flatMap { MeasureBest($0.tracking) } }

    @ViewBuilder
    private func page(_ history: ExerciseHistory) -> some View {
        switch tab {
        case .measure: measurePage(history)
        case .sets: setsPage(history)
        }
    }

    /// "Chest · Barbell · 52 workouts".
    var subtitle: String {
        let count = history?.sessions.count
        let sessions = count.map { "\($0) workout\($0 == 1 ? "" : "s")" }
        return [exercise?.detail, sessions].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
