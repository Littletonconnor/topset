import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The lift's sets under its name: the note, the lift's picture, then every set folded to a
/// line but one, which opens into a card. That one is the set the keypad
/// types into, else the next set to do; once none is left they're
/// all lines. Then Add set. Its own view, so only the open lift queries
/// its stats.
struct ExerciseSets: View {
    let exercise: WorkoutExercise
    /// Still finding its weight: no set counts as a new best yet.
    let isCalibrating: Bool
    let actions: LiftPage.Actions

    /// The lift's stats, for its best and a first time.
    @Query private var stats: [ExerciseStats]

    init(exercise: WorkoutExercise, isCalibrating: Bool = false, actions: LiftPage.Actions) {
        self.exercise = exercise
        self.isCalibrating = isCalibrating
        self.actions = actions
        let exerciseID = exercise.exerciseID
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID }))
    }

    var body: some View {
        let sets = exercise.orderedSets
        let open = Self.openSet(sets, typing: actions.typing?.set)
        let columns = exercise.columns
        let best = newBest
        return VStack(alignment: .leading, spacing: Space.s1) {
            if let note = exercise.note {
                Label(note, systemImage: "note.text")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
                    .padding(.bottom, Space.s1)
            }
            if actions.typing == nil {
                LiftPicture(
                    set: open ?? sets.last, gym: actions.gym, isBest: actions.newBestBand == exercise.id
                )
                .padding(.bottom, Space.s1)
            }
            ForEach(sets) { set in
                let label = WorkoutProgress.label(of: set, in: sets)
                if set.id == open?.id {
                    SetCard(
                        set: set,
                        label: label,
                        title: WorkoutProgress.title(of: set, label: label, in: sets),
                        columns: columns,
                        typing: actions.typing?.set.id == set.id ? actions.typing : nil,
                        takesRPE: actions.takesRPE(set),
                        plates: actions.plates(set),
                        heavier: actions.heavier(set),
                        hold: actions.hold?.setID == set.id ? actions.hold : nil,
                        actions: actions.sets
                    )
                    .padding(.vertical, Space.s1)
                    // The page scrolls to it by this id when the keypad opens on it.
                    .id(set.id)
                } else {
                    line(set, label: label, columns: columns, best: best)
                }
            }
            if let hint = firstTimeHint {
                Text(verbatim: hint).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
            AddSetLine(title: "Add set", action: actions.addSet)
        }
        .motion(.tap, value: actions.typing == nil)
    }

    /// A logged or later set as one line, with the new-best band under the
    /// set that just beat the lift's best.
    @ViewBuilder
    private func line(
        _ set: WorkoutSet, label: String, columns: SetColumns, best: (best: LiveBest, setID: String)?
    ) -> some View {
        SetLine(
            set: set, label: label, columns: columns,
            asksRPE: actions.asksRPE(set), isBest: best?.setID == set.id, actions: actions.sets)
        if let best, best.setID == set.id, actions.newBestBand == exercise.id {
            NewBestBand(best: best.best)
                .padding(.vertical, Space.s1)
                .motionTransition(.slide(.top))
        }
    }

    /// The set shown as a card: the one being typed into, else the next to log.
    static func openSet(_ sets: [WorkoutSet], typing: WorkoutSet?) -> WorkoutSet? {
        if let typing, sets.contains(where: { $0.id == typing.id }) { return typing }
        return sets.first(where: \.isToDo)
    }

    /// Today's best set, if it beats every earlier session; its line rings gold.
    /// Read from the stats this view already holds, as they stood before today.
    private var newBest: (best: LiveBest, setID: String)? {
        guard let stats = stats.first, let started = exercise.workout?.startedAt,
            (stats.bestAt ?? .distantPast) < started
        else { return nil }
        return exercise.liveBest(previousBestLb: stats.bestE1RMLb, isCalibrating: isCalibrating)
    }

    /// On a first time with no weight yet, what the RPE means for picking one.
    private var firstTimeHint: String? {
        guard stats.isEmpty, exercise.loadMode == .weight, let rpe = exercise.rpeRange,
            exercise.orderedSets.contains(where: { !$0.isLogged && $0.loadLb == nil })
        else { return nil }
        return "\(ExerciseReadout.effortHint(rpe: rpe))."
    }
}
