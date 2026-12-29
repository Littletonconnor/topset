import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One lift's page, the one every way into a lift lands on: the History
/// tab's Lifts list, a lift on a day, or a lift's History pill in a workout.
/// A lift opens on a sky with a loading pin for each workout or month, which answers how its
/// weight has moved and how often it is done, then next time and the latest workouts.
/// A hold's pins are its longest each time, a carry's its heaviest. Cardio has a page of its own,
/// `CardioScreen`. The figures load off the main thread; the screen
/// draws at once.
public struct ExerciseScreen: View {
    /// A link to this screen from a list: `NavigationLink(value: ExerciseScreen.Route(id))`.
    public struct Route: Hashable, Sendable {
        public let exerciseID: String
        /// The local day it was opened from, "2026-12-11": the picture starts on that workout.
        public let day: String?
        public init(_ exerciseID: String, day: String? = nil) {
            self.exerciseID = exerciseID
            self.day = day
        }
    }

    let exerciseID: String
    let day: String?

    /// The range picked last, on every lift. No dot in it: `@AppStorage` misses changes to a key that has one.
    static let spanKey = "liftSpan"

    @Environment(\.modelContext) var context
    @AppStorage(spanKey) private var kept = Period.year
    @State var history: ExerciseHistory?
    /// The lift's picture for the range, built off the main actor.
    @State var picture: SkyPicture?
    /// The pin that is touched, or the one for the day the page was opened from.
    @State var selected: LiftPins.Pin.ID?
    /// The range shown: the one kept, or a longer one that has something in it.
    @State private var period: Period?
    /// The range `picture` is for.
    @State private var drawn: Period?
    /// Every session as a row, worked out once on load.
    @State var rows: [SessionRows.Row] = []
    /// The note pinned to this exercise ("Seat 4, pin 6"), shown under its name.
    @State var pinned: String?
    /// What the progression rule has you do next time.
    @State var nextTime: (target: String, because: String)?
    @State var showsSessions = false
    /// It has been done before, known before its workouts are read.
    @State private var hasRecord = false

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
                SessionsScreen(
                    name: Catalog.name(exerciseID), rows: rows, measure: picture?.lift.measure, period: span)
            }
            .task(id: exerciseID) { await load() }
            .task(id: period) {
                // Cancelled when the period changes again, so a slow window never lands late.
                guard let history, let period, drawn != period else { return }
                let fresh = await draw(history, period)
                guard !Task.isCancelled else { return }
                show(fresh, period)
                selected = nil
            }
    }

    /// The switch: what it picks is kept for every lift.
    var span: Binding<Period> {
        Binding {
            period ?? kept
        } set: { picked in
            kept = picked
            period = picked
        }
    }

    private func show(_ fresh: SkyPicture, _ period: Period) {
        picture = fresh
        drawn = period
    }

    private func load() async {
        let athlete = Profile(context: context).current()
        pinned = athlete?.pinnedNote(for: exerciseID)
        let opening = ProgramBook(context: context).opens(exerciseID)
        if let stats = ExerciseStatsQuery.stats(for: exerciseID, in: context) {
            hasRecord = true
            nextTime = NextTimeCard.target(stats, opening: opening).map { ($0, opening?.because ?? stats.because) }
        }
        let loaded = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
        let isOpening = history == nil
        let reached = day.flatMap { LocalDate.date(from: $0) } ?? loaded.sessions.first?.date
        var opened = period ?? kept.reaching(reached)
        var fresh = await draw(loaded, opened)
        // The switch may have moved while this loaded; draw that range instead.
        if let period, period != opened {
            opened = period
            fresh = await draw(loaded, opened)
        }
        guard !Task.isCancelled else { return }
        show(fresh, opened)
        period = opened
        rows = SessionRows.rows(loaded, exerciseID: exerciseID)
        // Only the first time: on the way back from another page the lifter may have moved on.
        if isOpening { selected = day.flatMap(fresh.pin(on:)) }
        if loaded.sessions.isEmpty {
            nextTime = isMeasured ? NextTimeCard.start(exercise, opening: opening) : NextTimeCard.first(opening)
        }
        history = loaded
    }

    private func draw(_ history: ExerciseHistory, _ period: Period) async -> SkyPicture {
        let columns =
            isMeasured ? DaySummary.measuredColumns(exerciseID, sets: history.sessions.flatMap(\.sets)) : nil
        let lift = await LiftDots.make(
            history, since: period.start(), bodyweight: exercise?.loadingType == .bodyweight, columns: columns)
        return await SkyPicture.make(lift, over: period)
    }

    /// The switch is there from the second workout, once there is something to look back on.
    /// A lift with a record is taken to have one while its workouts are read, so nothing under the switch moves.
    var periods: [Period] { history.map { $0.sessions.count > 1 } ?? hasRecord ? Period.allCases : [] }

    var exercise: CatalogExercise? { Catalog.exercise(exerciseID) }
    /// A hold, a carry or a sprint, measured in time or distance rather than reps.
    private var isMeasured: Bool { exercise?.tracking.isMeasured ?? false }
}
