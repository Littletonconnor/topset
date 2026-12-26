import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One lift's page, the one every way into a lift lands on: the History
/// tab's Lifts list, a lift on a day, or a lift's History pill in a workout.
/// A lift opens on a sky with a dot for every workout, which answers how its
/// weight has moved and how often it is done, then next time and every session.
/// A hold's dots are its longest each time, a carry's its heaviest. Cardio has a page of its own,
/// `CardioScreen`. The figures load off the main thread; the screen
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

    let exerciseID: String
    let day: String?

    @Environment(\.modelContext) var context
    @State var history: ExerciseHistory?
    /// The lift's chart for the range, built off the main actor.
    @State var dots: LiftDots?
    /// The workout the lift's chart is touched on, or the day the page was opened from.
    @State var selectedDot: LiftDots.Dot?
    @State var period: Period = .year
    /// Every session as a row, worked out once on load.
    @State var rows: [SessionRows.Row] = []
    /// The note pinned to this exercise ("Seat 4, pin 6"), shown under its name.
    @State var pinned: String?
    /// How sure Topset is of the lift: "Finding its weight" while it learns.
    @State var calibration: Calibration?
    /// The latest workout with it.
    @State var lastTime: LastTime?
    /// What the progression rule has you do next time.
    @State var nextTime: (target: String, because: String)?
    @State var showsSessions = false

    public init(exerciseID: String, day: String? = nil) {
        self.exerciseID = exerciseID
        self.day = day
    }

    public var body: some View {
        if CardioExercises.isCardio(exerciseID) {
            CardioScreen(kind: .of(exerciseID))
        } else {
            liftBody
        }
    }

    private var liftBody: some View {
        liftPage
            .navigationDestination(isPresented: $showsSessions) {
                SessionsScreen(exerciseID: exerciseID, name: Catalog.name(exerciseID), rows: rows)
            }
            .task(id: exerciseID) { await load() }
            .task(id: period) {
                // Cancelled when the period changes again, so a slow window never lands late.
                guard let history else { return }
                let fresh = await chart(history, period)
                guard !Task.isCancelled else { return }
                dots = fresh
                selectedDot = nil
            }
    }

    private func load() async {
        let athlete = Profile(context: context).current()
        pinned = athlete?.pinnedNote(for: exerciseID)
        calibration = WorkoutLog(context: context).calibration(of: exerciseID)
        let opening = ProgramBook(context: context).nextOpening(of: exerciseID)
        if let stats = ExerciseStatsQuery.stats(for: exerciseID, in: context) {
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
        lastTime = LastTime(loaded, exerciseID: exerciseID)
        if let day { selectedDot = fresh.dots.first { LocalDate.string(for: $0.date) == day } }
        if loaded.sessions.isEmpty {
            nextTime = isMeasured ? NextTimeCard.start(exercise, opening: opening) : NextTimeCard.first(opening)
            // The card says its first sets find the weight.
            calibration = nil
        }
        history = loaded
    }

    private func chart(_ history: ExerciseHistory, _ period: Period) async -> LiftDots {
        let columns =
            isMeasured ? DaySummary.measuredColumns(exerciseID, sets: history.sessions.flatMap(\.sets)) : nil
        return await LiftDots.make(
            history, since: period.start(), bodyweight: exercise?.loadingType == .bodyweight, columns: columns)
    }

    /// The ranges worth offering for this lift.
    var periods: [Period] { Period.available(since: history?.sessions.last?.date) }

    var exercise: CatalogExercise? { Catalog.exercise(exerciseID) }
    /// A hold, a carry or a sprint, measured in time or distance rather than reps.
    private var isMeasured: Bool { exercise?.tracking.isMeasured ?? false }
}
