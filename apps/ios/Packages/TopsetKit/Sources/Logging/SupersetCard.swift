import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A superset's page on the live workout: its lifts as tiles across the top,
/// the one you're on ringed, with one ⋯ beside them; that lift's note and
/// picture; the set you're on in a card; then every other set in the order
/// they're done, 1A, 1B, 2A, 2B, a line each.
struct SupersetCard: View {
    let lifts: [WorkoutExercise]
    /// The ⋯, for the lift you're on.
    let menu: (WorkoutExercise) -> SupersetMenu
    /// A tile's press and hold.
    let liftMenu: (WorkoutExercise) -> SupersetLiftMenu
    /// Each lift's note for every workout.
    let pinned: (WorkoutExercise) -> LiftPage.Pinned?
    let dialogs: Dialogs
    let actions: LiftPage.Actions

    /// The lift tapped to do out of turn, until its set is logged. The screen
    /// holds it, so VoiceOver's double tap logs the set in the card.
    @Binding var chosen: WorkoutExercise.ID?

    /// The questions the ⋯ asks, drawn from it.
    struct Dialogs {
        let superset: RemoveSupersetDialog
        let lift: RemoveExerciseDialog
    }

    var body: some View {
        let sets = SupersetOrder.sets(of: lifts)
        let open = Self.openSet(sets, chosen: chosen, typing: actions.typing?.set)
        let current = (open ?? sets.last)?.exercise ?? lifts[0]
        VStack(alignment: .leading, spacing: Space.s1) {
            header(current)
                .padding(.bottom, Space.s2)
            if actions.typing == nil {
                LiftPicture(
                    set: open ?? sets.last, gym: actions.gym,
                    isBest: actions.newBestBand == (open ?? sets.last)?.exercise?.id
                )
                .padding(.bottom, Space.s1)
            }
            if let open { card(open) }
            OtherSets(sets: sets, open: open) { set in
                line(set, columns: set.exercise?.columns ?? SetColumns(tracking: .weightReps, loadMode: .weight))
            }
            AddSetLine(title: "Add round", action: actions.addSet)
        }
        .motion(.tap, value: actions.typing == nil)
        .onChange(of: sets.count(where: \.isLogged)) { chosen = nil }
    }

    /// The set in the card: the one being typed into, else the next one of the
    /// lift tapped, else the next in the round.
    static func openSet(_ sets: [WorkoutSet], chosen: WorkoutExercise.ID?, typing: WorkoutSet?) -> WorkoutSet? {
        if typing == nil, let chosen, let next = sets.first(where: { $0.isToDo && $0.exercise?.id == chosen }) {
            return next
        }
        return ExerciseSets.openSet(sets, typing: typing)
    }

    private func card(_ open: WorkoutSet) -> some View {
        let label = label(of: open)
        return SetCard(
            set: open,
            label: label,
            title: WorkoutProgress.title(of: open, label: label, in: open.exercise?.orderedSets ?? [open]),
            columns: open.exercise?.columns ?? SetColumns(tracking: .weightReps, loadMode: .weight),
            typing: actions.typing?.set.id == open.id ? actions.typing : nil,
            takesRPE: actions.takesRPE(open),
            plates: actions.toLoad(open),
            heavier: actions.heavier(open),
            hold: actions.hold?.setID == open.id ? actions.hold : nil,
            actions: actions.sets
        )
        .padding(.vertical, Space.s1)
        // One card from set to set, so the check never moves; the page scrolls to it by this id.
        .id(SetCard.place)
    }

    /// A logged or later set as one line, with the new-best mark and band a
    /// lift on its own gets.
    @ViewBuilder
    private func line(_ set: WorkoutSet, columns: SetColumns) -> some View {
        let best = set.isLogged ? set.exercise.flatMap(actions.best) : nil
        SetLine(
            set: set, label: label(of: set), columns: columns,
            asksRPE: actions.asksRPE(set), isBest: best?.setID == set.id, actions: actions.sets)
        if let best, best.setID == set.id, actions.newBestBand == set.exercise?.id {
            NewBestBand(best: best.best)
                .padding(.vertical, Space.s1)
                .motionTransition(.slide(.top))
        }
    }

    /// The lifts, and ⋯ for the one you're on and the superset; its note under them.
    private func header(_ current: WorkoutExercise) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s2) {
                SupersetTiles(lifts: lifts, current: current.id) { lift in
                    chosen = lift.id
                } menu: { lift in
                    liftMenu(lift)
                }
                MoreMenu("More for \(current.name)", placement: .inline) { menu(current) }
                    .modifier(dialogs.superset)
                    .modifier(dialogs.lift)
            }
            if let note = pinned(current) { LiftPage.pinnedLine(note).padding(.leading, Space.s1) }
        }
    }

    /// "1A", "2B", "WA".
    private func label(of set: WorkoutSet) -> String {
        WorkoutProgress.label(of: set, in: set.exercise?.orderedSets ?? [set])
    }
}
