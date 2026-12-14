import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One exercise across time, on one page: the estimated 1RM climbing over
/// the window you pick, your records for 1 to 10 reps, every
/// session's sets, then the 1RM drawn as a loaded bar with the next
/// milestone, and weight and reps per session. Opened from a day in
/// History, that day's sets lead and its session is marked.
/// The figures load off the main thread; the screen draws at once.
public struct ExerciseScreen: View {
    /// A link to this screen from a list: `NavigationLink(value: ExerciseScreen.Route(id))`.
    public struct Route: Hashable, Sendable {
        public let exerciseID: String
        /// The local day it was opened from, "2026-12-11".
        public let day: String?
        public init(_ exerciseID: String, day: String? = nil) {
            self.exerciseID = exerciseID
            self.day = day
        }
    }

    let exerciseID: String
    let day: String?

    @Environment(\.modelContext) private var context
    @State private var history: ExerciseHistory?
    /// Worked out once when the history loads, not on every render.
    @State var records: [RepRecords.Row<Date>] = []
    /// The latest session's date, so a record set in it shows blue.
    @State var newestSession: Date?
    /// The window's steps, work and shared days, built off the main actor.
    @State var figures = ExerciseHistory.Figures.empty
    @State var period: Period = .sixMonths
    /// The sessions on the day the screen was opened from, oldest first.
    @State var daySessions: [ExerciseHistory.Session] = []
    @State var dayIDs: Set<String> = []
    /// The default gym's bar and plates, which the estimate is drawn on.
    @State var gym = GymInput.standard
    /// The note pinned to this exercise ("Seat 4, pin 6"), shown under its name.
    @State var pinned: String?
    /// "Finding its weight" while Topset is still learning the lift.
    @State private var calibration: CalibrationState?

    public init(exerciseID: String, day: String? = nil) {
        self.exerciseID = exerciseID
        self.day = day
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                header
                if let history {
                    if history.sessions.isEmpty {
                        ContentUnavailableView(
                            "Not logged yet", glyph: "chart.xyaxis.line",
                            description: Text("Log this exercise once and its chart starts here."))
                    } else if let best = measureBest {
                        ExerciseDayCard(sessions: daySessions, exerciseID: exerciseID)
                        measureCard(history, best: best)
                        sessions(history)
                    } else {
                        let milestone = Self.milestone(figures, loading: loading)
                        ExerciseDayCard(sessions: daySessions, exerciseID: exerciseID)
                        climb(history, steps: figures.steps, milestone: milestone)
                        if records.contains(where: { $0.best != nil }) { recordsSection }
                        sessions(history)
                        ProgressHero(
                            history: history, figures: figures, milestone: milestone, loading: loading,
                            gym: Self.barGym(history, gym: gym, loading: loading))
                        weightAndReps(figures.work)
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: exerciseID) {
            let athlete = Profile(context: context).current()
            gym = athlete?.defaultGym?.input ?? .standard
            pinned = athlete?.pinnedNote(for: exerciseID)
            calibration = WorkoutLog(context: context).calibration(of: exerciseID)?.state
            let loaded = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
            let onDay = Array(loaded.sessions.filter { Self.isOn(day, $0) }.reversed())
            let asked = period
            var fresh = await ExerciseHistory.figures(loaded, since: asked.start())
            // The period may have changed while this loaded; build that window instead.
            if asked != period { fresh = await ExerciseHistory.figures(loaded, since: period.start()) }
            guard !Task.isCancelled else { return }
            figures = fresh
            daySessions = onDay
            dayIDs = Set(onDay.map(\.id))
            records = loaded.records()
            newestSession = loaded.sessions.first?.date
            history = loaded
        }
        .task(id: period) {
            // Cancelled when the period changes again, so a slow window never lands late.
            guard let history else { return }
            let fresh = await ExerciseHistory.figures(history, since: period.start())
            if !Task.isCancelled { figures = fresh }
        }
    }

    var exercise: CatalogExercise? { Catalog.exercise(exerciseID) }
    var loading: LoadingType { exercise?.traits.loadingType ?? .barbell }

    /// The one milestone the hero and the climb both aim at: the first above
    /// the best estimate ever, so a lower latest session never shows one
    /// already passed.
    static func milestone(_ figures: ExerciseHistory.Figures, loading: LoadingType) -> Milestone {
        Milestone.next(above: figures.bestLb ?? 0, loading: loading)
    }

    /// The gym to draw the estimate on, or nil when there is no honest bar to
    /// draw: not a barbell lift, or a working set lighter than the empty bar,
    /// so the lifter uses some other bar.
    static func barGym(_ history: ExerciseHistory, gym: GymInput, loading: LoadingType) -> GymInput? {
        guard loading == .barbell else { return nil }
        let underBar = history.sessions.contains { session in
            session.sets.contains { $0.type != .warmup && ($0.loadLb ?? gym.barLb) < gym.barLb }
        }
        return underBar ? nil : gym
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(exerciseID, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(exerciseID)).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(verbatim: subtitle).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                if let words = calibration.flatMap(Self.calibrationWords) {
                    Badge(verbatim: words).padding(.top, Space.s1)
                }
                if let pinned {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                        Image(glyph: "pin").foregroundStyle(Palette.ink3)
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

    /// "Finding its weight" or "Settling in"; nil once Topset knows the lift.
    static func calibrationWords(_ state: CalibrationState) -> String? {
        switch state {
        case .finding: String(localized: "Finding its weight")
        case .settling: String(localized: "Settling in")
        case .calibrated: nil
        }
    }

    static func isOn(_ day: String?, _ session: ExerciseHistory.Session) -> Bool {
        day != nil && LocalDate.string(for: session.date) == day
    }

}
