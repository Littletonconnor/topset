import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One lift's page, the one every way into a lift lands on: the History
/// tab's Lifts list, a lift on a day, or a lift's History pill in a workout.
/// A lift reads top to bottom in the order a lifter asks: what's my max,
/// how often do I do it, and at what weights and reps, then every session.
/// A hold, carry or piece of cardio charts its own best
/// over two tabs instead. The figures load off the main thread; the screen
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

    /// A hold's, carry's or cardio's tabs.
    enum Tab: Hashable {
        case measure, sets
    }

    let exerciseID: String
    let day: String?

    @Environment(\.modelContext) var context
    @State var history: ExerciseHistory?
    /// The window's steps, gaps and bests, built off the main actor.
    @State var figures = ExerciseHistory.Figures.empty
    @State var period: Period = .sixMonths
    @State var tab: Tab = .measure
    /// In how many recent weeks the lift was done, for How often.
    @State var weeks: LiftWeeks?
    /// The most reps at the weights done most lately, for Reps at your weights.
    @State var repsAtWeight: RepsAtWeight?
    /// The session the chart is touched on, or the day the page was opened from.
    @State var selected: TrendChart.Point?
    /// Every session as a row, worked out once on load.
    @State var rows: [SessionRows.Row] = []
    @State var records = LiftRecords(ExerciseHistory(sessions: []))
    @State var weekSets = WeekSets([], since: .distantPast)
    /// The note pinned to this exercise ("Seat 4, pin 6"), shown under its name.
    @State var pinned: String?
    /// How sure Topset is of the lift: "Finding its weight" while it learns,
    /// and the range strength is likely in.
    @State var calibration: Calibration?
    /// Last time, records and strength, worked out once on load.
    @State var lift = LiftPageFigures(ExerciseHistory(sessions: []), calibration: nil)
    /// The gym its plates come from.
    @State var gym = WeightUnit.current.standardGym
    /// What the progression rule has you do next time.
    @State var nextTime: (target: String, because: String)?
    @State var showsSessions = false
    @State var showsWeeks = false
    /// The lift's cues, opened from the row under its name.
    @State var showsGuide = false
    /// This week's finished workouts, for Your muscles this week.
    @Query var thisWeek: [Workout]

    public init(exerciseID: String, day: String? = nil) {
        self.exerciseID = exerciseID
        self.day = day
        let week = Calendar.iso.dateInterval(of: .weekOfYear, for: .now) ?? DateInterval(start: .now, duration: 0)
        _thisWeek = Query(WorkoutQuery.completed(in: week))
    }

    public var body: some View {
        // Every run and walk leads to Runs and walks: distance by week, not a lift's charts.
        if RunExercises.isRun(exerciseID) || RunExercises.isWalk(exerciseID) {
            RunsAndWalksScreen()
        } else {
            liftBody
        }
    }

    private var liftBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                header
                if let history {
                    if !history.sessions.isEmpty { guideRow }
                    if let nextTime {
                        NextTimeCard(target: nextTime.target, because: nextTime.because)
                    }
                    if let last = lift.lastTime { LastTimeCard(last: last) }
                    if history.sessions.isEmpty {
                        firstTime
                    } else if measureBest == nil {
                        liftPage(history)
                    } else {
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
        .titleOnScroll(Catalog.name(exerciseID), after: 64)
        // A hard edge under the bar, so a section title never reads through the back button.
        .scrollEdgeEffectStyle(.hard, for: .top)
        .background(Palette.bg)
        .navigationDestination(isPresented: $showsSessions) {
            SessionsScreen(exerciseID: exerciseID, name: Catalog.name(exerciseID), rows: rows)
        }
        .navigationDestination(isPresented: $showsWeeks) {
            WeeksScreen(exerciseID: exerciseID, name: Catalog.name(exerciseID), weeks: weekSets.weeks.reversed())
        }
        .sheet(isPresented: $showsGuide) {
            if let exercise {
                LiftGuideSheet(
                    exerciseID: exercise.id, name: exercise.name, muscles: exercise.muscles,
                    helpers: exercise.helperMuscles)
            }
        }
        .onChange(of: tab) { selected = nil }
        .task(id: exerciseID) { await load() }
        .task(id: period) {
            // Cancelled when the period changes again, so a slow window never lands late.
            guard let history else { return }
            let fresh = await ExerciseHistory.figures(history, since: period.start())
            guard !Task.isCancelled else { return }
            figures = fresh
            weekSets = WeekSets(history.sessions, since: period.start())
            selected = nil
        }
    }

    private func load() async {
        let athlete = Profile(context: context).current()
        pinned = athlete?.pinnedNote(for: exerciseID)
        if let own = athlete?.defaultGym?.input { gym = own }
        calibration = WorkoutLog(context: context).calibration(of: exerciseID)
        if let stats = ExerciseStatsQuery.stats(for: exerciseID, in: context) {
            let opening = ProgramBook(context: context).nextOpening(of: exerciseID)
            nextTime = NextTimeCard.target(stats, opening: opening).map { ($0, opening?.because ?? stats.because) }
        }
        let loaded = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
        let page = await LiftPageFigures.make(loaded, exerciseID: exerciseID, calibration: calibration)
        let often = await LiftWeeks.make(loaded)
        let atWeight = await RepsAtWeight.make(loaded)
        if !Period.available(since: loaded.sessions.last?.date).contains(period) { period = .all }
        let asked = period
        var fresh = await ExerciseHistory.figures(loaded, since: asked.start())
        // The period may have changed while this loaded; build that window instead.
        if asked != period { fresh = await ExerciseHistory.figures(loaded, since: period.start()) }
        guard !Task.isCancelled else { return }
        figures = fresh
        rows = SessionRows.rows(loaded, exerciseID: exerciseID)
        records = LiftRecords(loaded, tracking: exercise?.tracking ?? .weightReps)
        lift = page
        weeks = often
        repsAtWeight = atWeight
        weekSets = WeekSets(loaded.sessions, since: period.start())
        if let day, let step = figures.steps.first(where: { LocalDate.string(for: $0.date) == day }),
            figures.steps.count >= LiftPageFigures.lineFrom
        {
            selected = TrendChart.Point(
                id: step.id, date: step.date, value: WeightUnit.current.fromPounds(step.trendLb))
        }
        history = loaded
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
