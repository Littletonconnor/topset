import DesignSystem
import Store
import SwiftUI
import Training

/// Every set of the exercise in columns: the set, today's weight and reps,
/// the same set last time, and the check.
struct SetList: View {
    let sets: [WorkoutSet]
    /// Last session's sets, lined up by working-set number.
    let lastSets: [SetInput]
    let timed: Bool
    let actions: ExercisePage.Actions

    var body: some View {
        let next = sets.first { !$0.isLogged }
        let working = sets.filter { $0.type != .warmup }
        VStack(spacing: 0) {
            HStack(spacing: Space.s3) {
                SectionLabel("Set").fixedSize().frame(width: 24, alignment: .leading)
                SectionLabel("Today").frame(maxWidth: .infinity, alignment: .leading)
                SectionLabel("Last time").fixedSize().frame(width: 92, alignment: .leading)
                Color.clear.frame(width: HitTarget.min, height: 1)
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .accessibilityHidden(true)
            ForEach(sets) { set in
                let index = working.firstIndex { $0.id == set.id }
                SetLine(
                    set: set,
                    label: WorkoutProgress.label(of: set, in: sets),
                    phase: set.isLogged ? .done : set.id == next?.id ? .current : .upcoming,
                    last: index.flatMap { ExerciseReadout.last($0, of: lastSets) },
                    timed: timed,
                    onCheck: { actions.check(set) },
                    onEdit: { actions.edit(set, .weight) },
                    onOptions: { actions.setOptions(set) }
                )
            }
        }
    }
}
