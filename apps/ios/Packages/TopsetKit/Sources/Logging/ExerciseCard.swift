import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The exercise you're on, open: what it asks, last time, then Hevy's table
/// with every set beside the same set last time. Tap the header to fold it;
/// the ⋯ button holds everything else you can do to the lift.
struct ExerciseCard: View {
    let exercise: WorkoutExercise
    let showsLastTime: Bool
    let menu: ExerciseMenu
    let actions: Actions

    /// What the card can ask the workout for.
    struct Actions {
        let check: (WorkoutSet) -> Void
        let edit: (WorkoutSet, SetEntry.Field) -> Void
        let setOptions: (WorkoutSet) -> Void
        let addSet: () -> Void
        let fold: () -> Void
        /// The set whose RPE is still to ask, and how to record it.
        let asksRPE: WorkoutSet?
        let rate: (Double) -> Void
    }

    /// The lift's stats, for last time.
    @Query private var stats: [ExerciseStats]

    init(exercise: WorkoutExercise, showsLastTime: Bool, menu: ExerciseMenu, actions: Actions) {
        self.exercise = exercise
        self.showsLastTime = showsLastTime
        self.menu = menu
        self.actions = actions
        let exerciseID = exercise.exerciseID
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID }))
    }

    var body: some View {
        let sets = exercise.orderedSets
        let next = sets.first { !$0.isLogged }
        let working = sets.filter { $0.type != .warmup }
        VStack(alignment: .leading, spacing: Space.s2) {
            header
            if let cue { Text(cue).font(.topsetFootnote).foregroundStyle(Palette.ink2).padding(.horizontal, Space.s1) }
            if let note = exercise.note {
                Label(note, systemImage: "note.text")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
            tableHeader
            ForEach(sets) { set in
                let index = working.firstIndex { $0.id == set.id }
                SetRow(
                    set: set,
                    label: WorkoutProgress.label(of: set, in: sets),
                    phase: set.isLogged ? .done : set.id == next?.id ? .current : .upcoming,
                    last: lastSets.isEmpty ? nil : .some(index.flatMap { ExerciseReadout.last($0, of: lastSets) }),
                    timed: timed,
                    asksRPE: actions.asksRPE?.id == set.id,
                    onRate: actions.rate,
                    onCheck: { actions.check(set) },
                    onEdit: { actions.edit(set, $0) },
                    onOptions: { actions.setOptions(set) }
                )
            }
            Button(action: actions.addSet) {
                Label("Add set", systemImage: "plus")
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            }
            .buttonStyle(.plain)
            .padding(.top, Space.s1)
        }
        .padding(.horizontal, Space.s2)
        .padding(.vertical, Space.s3)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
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

    /// "Last time 185 × 10 · 10 · 9". With no history: that it's the first
    /// time and, for a lift planned by effort, what the RPE means for the weight.
    private var cue: String? {
        if let line = ExerciseReadout.line(lastSets) { return String(localized: "Last time \(line)") }
        guard showsLastTime, stats.isEmpty else {
            return ExerciseReadout.target(reps: exercise.repRange, rpe: exercise.rpeRange)
        }
        let needsWeight = exercise.orderedSets.contains { $0.loadLb == nil } && catalog?.tracking != .reps && !timed
        if needsWeight, let rpe = exercise.rpeRange {
            return String(localized: "First time on this lift. \(ExerciseReadout.effortHint(rpe: rpe)).")
        }
        return String(localized: "First time on this lift.")
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            Button(action: actions.fold) {
                HStack(spacing: Space.s3) {
                    ExerciseIcon(exercise.exerciseID, size: 44, style: .current)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(2)
                        Text(verbatim: planLine).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint("Folds the exercise")
            Menu {
                menu
            } label: {
                Image(systemName: "ellipsis")
                    .font(.callout.weight(.bold))
                    .foregroundStyle(Palette.ink2)
                    .frame(width: 32, height: 32)
                    .background(Palette.fillControl, in: .circle)
                    .frame(width: HitTarget.min, height: HitTarget.min)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Options for \(exercise.name)")
        }
        .padding(.leading, Space.s1)
        .contextMenu { menu }
    }

    /// "3 × 8–10 @ 8 · rest 2:00".
    private var planLine: String {
        let rpe = exercise.rpeRange.map(Self.rpeText) ?? ""
        let rest = PlanText.rest(Catalog.defaultRest(exercise.exerciseID))
        return "\(exercise.planText)\(rpe) · rest \(rest)"
    }

    /// " @ 8", or " @ 7–8".
    private static func rpeText(_ range: Bounds) -> String {
        let high = decimalText(range.max)
        return range.min == range.max ? " @ \(high)" : " @ \(decimalText(range.min))–\(high)"
    }

    private var tableHeader: some View {
        HStack(spacing: Space.s1) {
            column("Set").frame(width: SetTable.set)
            if lastSets.isEmpty {
                Spacer(minLength: 0)
            } else {
                column("Last time").frame(maxWidth: .infinity, alignment: .leading)
            }
            if timed {
                column("Time").frame(width: SetTable.load + SetTable.reps)
            } else {
                column("lb").frame(width: SetTable.load)
                column("Reps").frame(width: SetTable.reps)
            }
            column("RPE").frame(width: SetTable.rpe)
            Color.clear.frame(width: SetTable.check, height: 1)
        }
        .padding(.horizontal, Space.s1)
        .padding(.top, Space.s1)
        .accessibilityHidden(true)
    }

    private func column(_ title: LocalizedStringKey) -> some View {
        Text(title).font(.topsetMicro).textCase(.uppercase).tracking(0.6).foregroundStyle(Palette.ink3)
    }
}
