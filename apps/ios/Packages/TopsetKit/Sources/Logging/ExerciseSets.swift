import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The lift's sets under its name: the note, then every set folded to a
/// line but one, which opens into a card. That one is the set the keypad
/// types into, else the next set to log; once every set is logged they're
/// all lines. Then Add set. Its own view, so only the open lift queries
/// its stats.
struct ExerciseSets: View {
    let exercise: WorkoutExercise
    let showsLastTime: Bool
    /// Still finding its weight: no set counts as a new best yet.
    let isCalibrating: Bool
    let actions: LiftPage.Actions

    /// The lift's stats, for last time.
    @Query private var stats: [ExerciseStats]

    init(exercise: WorkoutExercise, showsLastTime: Bool, isCalibrating: Bool = false, actions: LiftPage.Actions) {
        self.exercise = exercise
        self.showsLastTime = showsLastTime
        self.isCalibrating = isCalibrating
        self.actions = actions
        let exerciseID = exercise.exerciseID
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID }))
    }

    var body: some View {
        let sets = exercise.orderedSets
        let open = Self.openSet(sets, typing: actions.typing?.set)
        let working = sets.filter { $0.type != .warmup }
        let columns = exercise.columns
        let best = newBest
        return VStack(alignment: .leading, spacing: Space.s1) {
            if let note = exercise.note {
                Label(note, glyph: "note.text")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
                    .padding(.bottom, Space.s1)
            }
            ForEach(sets) { set in
                let label = WorkoutProgress.label(of: set, in: sets)
                if set.id == open?.id {
                    SetCard(
                        set: set,
                        label: label,
                        columns: columns,
                        typing: actions.typing?.set.id == set.id ? actions.typing : nil,
                        takesRPE: actions.takesRPE(set),
                        targetRPE: ExerciseReadout.targetRPE(exercise.rpeRange),
                        lastLine: lastLine(of: set, working: working),
                        hold: actions.hold?.setID == set.id ? actions.hold : nil,
                        actions: actions.sets
                    )
                    .padding(.vertical, Space.s1)
                } else {
                    line(set, label: label, columns: columns, best: best)
                }
            }
            if let hint = firstTimeHint {
                Text(verbatim: hint).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
            Button(action: actions.addSet) {
                Label("Add set", glyph: "plus")
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            }
            .buttonStyle(.plain)
            .padding(.top, Space.s2)
        }
    }

    /// A logged or later set as one line, with the new-best band under the
    /// set that just beat the lift's best.
    @ViewBuilder
    private func line(
        _ set: WorkoutSet, label: String, columns: SetColumns, best: (best: LiveBest, setID: String)?
    ) -> some View {
        SetLine(
            set: set, label: label, columns: columns,
            asksRPE: actions.asksRPE?.id == set.id, isBest: best?.setID == set.id, actions: actions.sets)
        if let best, best.setID == set.id, actions.newBestBand == exercise.id {
            NewBestBand(best: best.best)
                .padding(.vertical, Space.s1)
                .motionTransition(.slide(.top))
        }
    }

    /// The set shown as a card: the one being typed into, else the next to log.
    static func openSet(_ sets: [WorkoutSet], typing: WorkoutSet?) -> WorkoutSet? {
        if let typing, sets.contains(where: { $0.id == typing.id }) { return typing }
        return sets.first { !$0.isLogged }
    }

    /// "Last time 110 × 8" for a working set, "First time" on a lift with
    /// no history, nil for a warm-up, past last time's sets, or with last
    /// time turned off.
    private func lastLine(of set: WorkoutSet, working: [WorkoutSet]) -> String? {
        guard showsLastTime, set.type != .warmup else { return nil }
        guard !stats.isEmpty else { return String(localized: "First time") }
        guard let index = working.firstIndex(where: { $0.id == set.id }),
            let figure = ExerciseReadout.last(index, of: lastSets, columns: exercise.columns)
        else { return nil }
        return String(localized: "Last time \(figure)")
    }

    /// Today's best set, if it beats every earlier session; its line rings gold.
    /// Read from the stats this view already holds, as they stood before today.
    private var newBest: (best: LiveBest, setID: String)? {
        guard let stats = stats.first, let started = exercise.workout?.startedAt,
            (stats.bestAt ?? .distantPast) < started
        else { return nil }
        return exercise.liveBest(previousBestLb: stats.bestE1RMLb, isCalibrating: isCalibrating)
    }

    /// Last session's sets, from before this workout began.
    private var lastSets: [SetInput] {
        guard let stats = stats.first, let started = exercise.workout?.startedAt, stats.lastPerformedAt < started
        else { return [] }
        return stats.lastSets
    }

    /// On a first time with no weight yet, what the RPE means for picking one.
    private var firstTimeHint: String? {
        guard stats.isEmpty, exercise.loadMode == .weight, let rpe = exercise.rpeRange,
            exercise.orderedSets.contains(where: { !$0.isLogged && $0.loadLb == nil })
        else { return nil }
        return "\(ExerciseReadout.effortHint(rpe: rpe))."
    }
}
