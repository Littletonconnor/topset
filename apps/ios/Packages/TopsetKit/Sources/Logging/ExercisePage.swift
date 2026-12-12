import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One exercise of the live workout, on its own page: what it is and what it
/// asks, last time in one line, the set you're on as a big card (or a done
/// card), every set beside last time's, and the last three sessions.
struct ExercisePage: View {
    let exercise: WorkoutExercise
    let gym: GymInput?
    let showsLastTime: Bool
    let actions: Actions

    @Environment(\.modelContext) private var context
    /// The lift's stats, for last time and the best so far.
    @Query private var stats: [ExerciseStats]
    @State private var history: [PastSession] = []

    /// What a page can ask the workout for.
    struct Actions {
        let check: (WorkoutSet) -> Void
        let edit: (WorkoutSet, SetEntry.Field) -> Void
        let setOptions: (WorkoutSet) -> Void
        let exerciseOptions: () -> Void
    }

    init(exercise: WorkoutExercise, gym: GymInput?, showsLastTime: Bool, actions: Actions) {
        self.exercise = exercise
        self.gym = gym
        self.showsLastTime = showsLastTime
        self.actions = actions
        let exerciseID = exercise.exerciseID
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID }))
    }

    var body: some View {
        let sets = exercise.orderedSets
        let working = sets.filter { $0.type != .warmup }
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                header
                if let lastLine { lastTimeRow(lastLine) }
                card(sets: sets, working: working)
                SetList(sets: sets, lastSets: lastSets, timed: timed, actions: actions)
                if showsLastTime, !history.isEmpty { historySection }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s8)
        }
        .scrollIndicators(.hidden)
        .task(id: exercise.id) {
            let loaded = await ExerciseHistoryQuery.load(exercise.exerciseID, from: context.container)
            history = PastSession.recent(from: loaded, before: exercise.workout?.startedAt ?? .now)
        }
    }

    private var catalog: CatalogExercise? { Catalog.exercise(exercise.exerciseID) }
    private var timed: Bool { catalog?.tracking == .time }
    /// Last session's working sets, from before this workout began.
    private var lastSets: [SetInput] {
        guard showsLastTime, let stats = stats.first, let started = exercise.workout?.startedAt,
            stats.lastPerformedAt < started
        else { return [] }
        return stats.lastSets
    }

    private var lastLine: String? { ExerciseReadout.line(lastSets) }

    private var header: some View {
        HStack(spacing: Space.s4) {
            ExerciseIcon(exercise.exerciseID, size: 72, style: .tile)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                    .lineLimit(2).minimumScaleFactor(0.8)
                Text(verbatim: planLine).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
        .onLongPressGesture(minimumDuration: 0.4, perform: actions.exerciseOptions)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityAction(named: "Options", actions.exerciseOptions)
    }

    /// "4 × 4–6 · rest 3:00".
    private var planLine: String {
        let rest = PlanText.rest(Catalog.defaultRest(exercise.exerciseID))
        return "\(exercise.planText) · rest \(rest)"
    }

    private func lastTimeRow(_ line: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Last time").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            if let date = stats.first?.lastPerformedAt {
                Text(date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            Text(verbatim: line).font(.topsetCallout.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func card(sets: [WorkoutSet], working: [WorkoutSet]) -> some View {
        if let next = sets.first(where: { !$0.isLogged }) {
            SetCard(
                set: next,
                number: (working.firstIndex { $0.id == next.id } ?? 0) + 1,
                of: working.count,
                target: next.type == .warmup ? "Warm-up" : target,
                hint: hint(for: next),
                loadsWeight: SetEntrySheet.loadsWeight(next),
                timed: timed
            ) { actions.edit(next, $0) }
        } else if !sets.isEmpty {
            let logged = working.map(\.input)
            let top = ExerciseReadout.top(logged)
            DoneCard(
                name: exercise.name,
                sets: working.count,
                topSet: top.map { ExerciseReadout.set(loadLb: $0.loadLb, reps: $0.reps) },
                isBest: isBest(top)
            )
        }
    }

    private var target: String? { ExerciseReadout.target(reps: exercise.repRange, rpe: exercise.rpeRange) }

    /// Plates per side for a barbell, or what the RPE means when the plan set no weight.
    private func hint(for set: WorkoutSet) -> String? {
        if let gym, let load = set.loadLb, catalog?.loadingType == .barbell {
            return PlateMath.hint(loadLb: load, gym: gym)
        }
        if exercise.targetLoadLb == nil, let rpe = exercise.rpeRange { return ExerciseReadout.effortHint(rpe: rpe) }
        return nil
    }

    private func isBest(_ top: SetInput?) -> Bool {
        guard let top, let catalog, let best = stats.first?.bestE1RMLb,
            let estimate = try? E1RM.estimate(top, tracking: catalog.tracking, loadingType: catalog.loadingType).get()
        else { return false }
        return estimate.e1rmLb > best
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("History").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(history) { session in
                    if session.id != history.first?.id { Divider().padding(.leading, Space.s4) }
                    PastSessionRow(session: session)
                }
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        }
    }
}
