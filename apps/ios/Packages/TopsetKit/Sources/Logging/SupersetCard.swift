import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A superset's page on the live workout: its title with the rest after each
/// round and ⋯ for the whole superset, a line per lift with its letter and
/// its ⋯, the picture of the lift you're on, then the sets in the order they're done: 1A, 1B, 2A, 2B, each
/// folded to a line but the one you're on, which opens into a card.
struct SupersetCard: View {
    let lifts: [WorkoutExercise]
    let menu: SupersetMenu
    let liftMenu: (WorkoutExercise) -> SupersetLiftMenu
    /// Each lift's note for every workout, shown under its name.
    let pinned: (WorkoutExercise) -> LiftPage.Pinned?
    let dialogs: Dialogs
    let actions: LiftPage.Actions

    /// The questions the ⋯ menus ask, each drawn from the ⋯ that asked.
    struct Dialogs {
        let superset: RemoveSupersetDialog
        let lift: (WorkoutExercise) -> RemoveExerciseDialog
    }

    var body: some View {
        let sets = SupersetOrder.sets(of: lifts)
        let open = ExerciseSets.openSet(sets, typing: actions.typing?.set)
        VStack(alignment: .leading, spacing: Space.s1) {
            header
            ForEach(lifts) { lift in liftLine(lift) }
                .padding(.bottom, Space.s1)
            if actions.typing == nil {
                LiftPicture(
                    set: open ?? sets.last, gym: actions.gym,
                    isBest: actions.newBestBand == (open ?? sets.last)?.exercise?.id
                )
                .padding(.bottom, Space.s1)
            }
            ForEach(sets) { set in
                let columns = set.exercise?.columns ?? SetColumns(tracking: .weightReps, loadMode: .weight)
                if set.id == open?.id {
                    SetCard(
                        set: set,
                        label: label(of: set),
                        title: WorkoutProgress.title(ofLabel: label(of: set)),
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
                    line(set, columns: columns)
                }
            }
            AddSetLine(title: "Add round", action: actions.addSet)
        }
        .motion(.tap, value: actions.typing == nil)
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

    /// "Superset", "rest 1:30 after each round", and ⋯ for the superset.
    private var header: some View {
        HStack(alignment: .titleMiddle, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Superset").font(.topsetTitle1).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: Self.restLine(lifts))
                    .font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
                    .maxLines(1)
            }
            .titleMiddle(.title1)
            Spacer(minLength: 0)
            MoreMenu("More for the superset", placement: .inline) { menu }
                .modifier(dialogs.superset)
        }
        .padding(.leading, Space.s1)
        .contextMenu { menu }
    }

    /// One lift: its letter over the Set column, its ⋯ over the check, and
    /// its pinned note under its name.
    private func liftLine(_ lift: WorkoutExercise) -> some View {
        let liftMenu = liftMenu(lift)
        return HStack(spacing: Space.s1) {
            StepNumber(letter: lift.supersetPlace ?? "")
            ExerciseIcon(lift.exerciseID, size: 32)
            VStack(alignment: .leading, spacing: 0) {
                Text(lift.name).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink).maxLines(1)
                if let note = pinned(lift) { LiftPage.pinnedLine(note) }
            }
            .padding(.leading, Space.s1)
            Spacer(minLength: 0)
            MoreMenu("More for \(lift.name)", placement: .inline, width: HitTarget.min) { liftMenu }
                .modifier(dialogs.lift(lift))
        }
        .padding(.horizontal, Space.s1)
        .contextMenu { liftMenu }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("\(lift.supersetPlace ?? ""), \(lift.name)"))
    }

    /// "1A", "2B", "WA".
    private func label(of set: WorkoutSet) -> String {
        WorkoutProgress.label(of: set, in: set.exercise?.orderedSets ?? [set])
    }

    /// "rest 1:30 after each round".
    static func restLine(_ lifts: [WorkoutExercise]) -> String {
        let usual = lifts.last.map { $0.restSeconds ?? Catalog.defaultRest($0.exerciseID) }
        let seconds = lifts.first?.supersetRestSeconds ?? usual ?? RestSetting.current.accessory
        return String(localized: "rest \(PlanText.rest(seconds)) after each round")
    }
}
