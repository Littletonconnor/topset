import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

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

    /// The lift's stats, for last time's numbers beside each set.
    @Query private var stats: [ExerciseStats]

    init(
        entry: WorkoutProgress.Entry,
        current: WorkoutSet?,
        showsLastTime: Bool,
        actions: ExerciseSection.Actions
    ) {
        self.entry = entry
        self.current = current
        self.showsLastTime = showsLastTime
        onCheck = actions.check
        onEdit = actions.edit
        onSetOptions = actions.setOptions
        onExerciseOptions = actions.exerciseOptions
        let exerciseID = entry.exercise.exerciseID
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID }))
    }

    /// What a set row can ask for.
    struct Actions {
        let check: (WorkoutSet) -> Void
        let edit: (WorkoutSet, SetEntry.Field) -> Void
        let setOptions: (WorkoutSet) -> Void
        let exerciseOptions: () -> Void
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            header
            columnLabels
            ForEach(entry.sets) { set in
                SetRow(
                    set: set,
                    label: WorkoutProgress.label(of: set, in: entry.sets),
                    state: phase(of: set),
                    previous: showsLastTime ? previous(of: set) : nil,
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
        entry.exercise.planText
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

    /// "230 × 6": the same working set last time, before this workout began.
    private func previous(of set: WorkoutSet) -> String? {
        guard set.type != .warmup, let stats = stats.first,
            let started = entry.exercise.workout?.startedAt, stats.lastPerformedAt < started
        else { return nil }
        let index = entry.sets.filter { $0.type != .warmup }.firstIndex { $0.id == set.id }
        let last = stats.lastSets.filter { $0.type != .warmup }
        guard let index, index < last.count, let reps = last[index].reps else { return nil }
        return last[index].loadLb.map { "\(poundsText($0)) × \(reps)" } ?? "\(reps) reps"
    }

    private func phase(of set: WorkoutSet) -> SetRow.Phase {
        if set.isLogged { return .done }
        return set.id == current?.id ? .current : .upcoming
    }
}
