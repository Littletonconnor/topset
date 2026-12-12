import DesignSystem
import Store
import SwiftUI

/// One exercise in the live workout: its icon, name and plan, then a row per
/// set. Press and hold the header for the exercise's options.
struct ExerciseSection: View {
    let entry: WorkoutProgress.Entry
    let current: WorkoutSet?
    /// Show last time's sets under the name; a setting, on by default.
    let showsLastTime: Bool
    let onCheck: (WorkoutSet) -> Void
    let onEdit: (WorkoutSet, SetEntry.Field) -> Void
    let onSetOptions: (WorkoutSet) -> Void
    let onExerciseOptions: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            header
            columnLabels
            ForEach(entry.sets) { set in
                SetRow(
                    set: set,
                    label: WorkoutProgress.label(of: set, in: entry.sets),
                    state: phase(of: set),
                    onCheck: { onCheck(set) },
                    onEdit: { onEdit(set, $0) },
                    onOptions: { onSetOptions(set) }
                )
            }
        }
        .padding(.vertical, Space.s4)
        .padding(.horizontal, Space.s2)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }

    private var isCurrent: Bool {
        guard let current else { return false }
        return entry.sets.contains { $0.id == current.id }
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(entry.exercise.exerciseID, size: 48, style: isCurrent ? .current : .tile)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.exercise.name)
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: subtitle)
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s2)
        .contentShape(.rect)
        .onLongPressGesture(minimumDuration: 0.4, perform: onExerciseOptions)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityAction(named: "Options", onExerciseOptions)
    }

    private var subtitle: String {
        let plan = entry.exercise.planText
        guard showsLastTime, let last = entry.exercise.lastTime else { return plan }
        return "\(plan) · last \(last)"
    }

    private var columnLabels: some View {
        HStack(spacing: Space.s3) {
            SectionLabel("Set").fixedSize().frame(width: 30, alignment: .leading)
            SectionLabel("Weight").frame(maxWidth: .infinity, alignment: .leading)
            SectionLabel("Reps").frame(maxWidth: .infinity, alignment: .leading)
            Color.clear.frame(width: HitTarget.gym, height: 1)
        }
        .padding(.leading, Space.s3)
        .padding(.trailing, Space.s1)
        .padding(.top, Space.s2)
        .accessibilityHidden(true)
    }

    private func phase(of set: WorkoutSet) -> SetRow.Phase {
        if set.isLogged { return .done }
        return set.id == current?.id ? .current : .upcoming
    }
}
