import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One lift's page, the one every way into a lift lands on: the History
/// tab's Lifts list, a lift on a day, or See full history in a workout.
/// A lift reads top to bottom in the order a lifter asks: what to do next
/// time, what they did last time, the records it can beat, then strength
/// (a range until three sessions draw a line) and the sessions. Sets a week
/// is a row at the end. A hold, carry or piece of cardio charts its own best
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
    /// The session the chart is touched on, or the day the page was opened from.
    @State var selected: TrendChart.Point?
    /// Every session as a row, worked out once on load.
    @State var rows: [SessionRows.Row] = []
    @State var records = LiftRecords(ExerciseHistory(sessions: []))
    @State var weekSets = WeekSets([], since: .distantPast)
    /// The note pinned to this exercise ("Seat 4, pin 6"), shown under its name.
    @State private var pinned: String?
    /// How sure Topset is of the lift: "Finding its weight" while it learns,
    /// and the range strength is likely in.
    @State var calibration: Calibration?
    /// Last time, records and strength, worked out once on load.
    @State var lift = LiftPageFigures(ExerciseHistory(sessions: []), calibration: nil)
    /// What the progression rule has you do next time.
    @State var nextTime: (target: String, because: String)?
    @State var showsSessions = false
    @State var showsWeeks = false
    @State var showsSetsAWeek = false
    /// This week's finished workouts, for Your muscles this week.
    @Query var thisWeek: [Workout]

    public init(exerciseID: String, day: String? = nil) {
        self.exerciseID = exerciseID
        self.day = day
        let week = Calendar.iso.dateInterval(of: .weekOfYear, for: .now) ?? DateInterval(start: .now, duration: 0)
        _thisWeek = Query(WorkoutQuery.completed(in: week))
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                header
                if let history {
                    if history.sessions.isEmpty {
                        if let nextTime {
                            NextTimeCard(target: nextTime.target, because: nextTime.because)
                        }
                        ContentUnavailableView(
                            "Your sessions show here", systemImage: "chart.xyaxis.line",
                            description: Text("Log this lift once and its page starts with that session."))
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
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showsSessions) {
            SessionsScreen(name: Catalog.name(exerciseID), rows: rows)
        }
        .navigationDestination(isPresented: $showsWeeks) {
            WeeksScreen(name: Catalog.name(exerciseID), weeks: weekSets.weeks.reversed())
        }
        .navigationDestination(isPresented: $showsSetsAWeek) {
            if let history { setsAWeekScreen(history) }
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
        calibration = WorkoutLog(context: context).calibration(of: exerciseID)
        if let stats = ExerciseStatsQuery.stats(for: exerciseID, in: context), let target = NextTimeCard.target(stats) {
            nextTime = (target, stats.because)
        }
        let loaded = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
        let page = await LiftPageFigures.make(loaded, exerciseID: exerciseID, calibration: calibration)
        let asked = period
        var fresh = await ExerciseHistory.figures(loaded, since: asked.start())
        // The period may have changed while this loaded; build that window instead.
        if asked != period { fresh = await ExerciseHistory.figures(loaded, since: period.start()) }
        guard !Task.isCancelled else { return }
        figures = fresh
        rows = SessionRows.rows(loaded, exerciseID: exerciseID)
        records = LiftRecords(loaded, tracking: exercise?.tracking ?? .weightReps)
        lift = page
        weekSets = WeekSets(loaded.sessions, since: period.start())
        if let day, let step = figures.steps.first(where: { LocalDate.string(for: $0.date) == day }),
            figures.steps.count >= LiftPageFigures.lineFrom
        {
            selected = TrendChart.Point(
                id: step.id, date: step.date, value: WeightUnit.current.fromPounds(step.trendLb))
        }
        history = loaded
    }

    var exercise: CatalogExercise? { Catalog.exercise(exerciseID) }
    var measureBest: MeasureBest? { exercise.flatMap { MeasureBest($0.tracking) } }

    @ViewBuilder
    private func page(_ history: ExerciseHistory) -> some View {
        switch tab {
        case .measure: measurePage(history)
        case .sets: setsPage(history)
        }
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(exerciseID, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(exerciseID)).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(verbatim: subtitle).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                if let words = calibration.flatMap({ Self.calibrationWords($0.state) }) {
                    Badge(verbatim: words).padding(.top, Space.s1)
                }
                if let pinned {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                        Image(systemName: "pin").foregroundStyle(Palette.ink3)
                        Text(verbatim: pinned)
                    }
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.top, Space.s1)
                }
            }
        }
        .padding(.top, Space.s2)
        .accessibilityElement(children: .combine)
    }

    /// "Chest · Barbell · 52 sessions".
    private var subtitle: String {
        let count = history?.sessions.count
        let sessions = count.map { "\($0) session\($0 == 1 ? "" : "s")" }
        return [exercise?.detail, sessions].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
