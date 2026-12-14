import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The open card's body: the cue, the note, the table of sets and Add set.
/// Its own view, so only the open lift queries its stats; folded cards on
/// a resumed workout cost nothing to build.
struct ExerciseSets: View {
    let exercise: WorkoutExercise
    let showsLastTime: Bool
    let actions: LiftPage.Actions

    /// The lift's stats, for last time.
    @Query private var stats: [ExerciseStats]

    init(exercise: WorkoutExercise, showsLastTime: Bool, actions: LiftPage.Actions) {
        self.exercise = exercise
        self.showsLastTime = showsLastTime
        self.actions = actions
        let exerciseID = exercise.exerciseID
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID }))
    }

    var body: some View {
        let sets = exercise.orderedSets
        let next = sets.first { !$0.isLogged }
        let working = sets.filter { $0.type != .warmup }
        let last = lastSets
        let columns = exercise.columns
        return VStack(alignment: .leading, spacing: Space.s2) {
            if let cue { Text(cue).font(.topsetFootnote).foregroundStyle(Palette.ink2).padding(.horizontal, Space.s1) }
            if let note = exercise.note {
                Label(note, glyph: "note.text")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
            SetTableHeader(showsLastTime: !last.isEmpty, columns: columns)
            ForEach(sets) { set in
                let index = working.firstIndex { $0.id == set.id }
                SetRow(
                    set: set,
                    label: WorkoutProgress.label(of: set, in: sets),
                    phase: set.isLogged ? .done : set.id == next?.id ? .current : .upcoming,
                    last: last.isEmpty
                        ? nil : .some(index.flatMap { ExerciseReadout.last($0, of: last, columns: columns) }),
                    columns: columns,
                    asksRPE: actions.asksRPE?.id == set.id,
                    targetRPE: targetRPE,
                    onRate: actions.rate,
                    onCheck: { actions.check(set) },
                    onEdit: { actions.edit(set, $0) },
                    onOptions: { actions.setOptions(set) },
                    onDelete: { actions.delete(set) },
                    hold: actions.hold?.setID == set.id ? actions.hold : nil
                )
            }
            Button(action: actions.addSet) {
                Label("Add set", glyph: "plus")
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            }
            .buttonStyle(.plain)
            .padding(.top, Space.s1)
        }
    }

    /// "8" or "7–8": the effort the plan asks for, or nil without one.
    private var targetRPE: String? {
        exercise.rpeRange.map { range in
            range.min == range.max ? decimalText(range.max) : "\(decimalText(range.min))–\(decimalText(range.max))"
        }
    }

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
        if let line = ExerciseReadout.line(lastSets, columns: exercise.columns) {
            return String(localized: "Last time \(line)")
        }
        guard showsLastTime, stats.isEmpty else {
            if let measure = exercise.measure {
                return ExerciseReadout.target(measure, columns: exercise.columns, rpe: exercise.rpeRange)
            }
            return ExerciseReadout.target(reps: exercise.repRange, rpe: exercise.rpeRange)
        }
        let needsWeight = exercise.orderedSets.contains { $0.loadLb == nil } && exercise.loadMode == .weight
        if needsWeight, let rpe = exercise.rpeRange {
            return String(localized: "First time on this lift. \(ExerciseReadout.effortHint(rpe: rpe)).")
        }
        return String(localized: "First time on this lift.")
    }
}
