import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One exercise on the live workout's page: the open card for the lift
/// you're on, a folded line for the rest, each with the same ⋯ menu.
extension LiveWorkoutScreen {
    /// The page's list: your AI's waiting change, the stats, every lift and
    /// Add exercise. Its own function, with each row's type spelled out, so
    /// the body type-checks quickly.
    func list(_ progress: WorkoutProgress) -> some View {
        let rows: [ExerciseRow] = ExerciseRow.rows(progress.entries)
        let count: Int = rows.count
        return LazyVStack(alignment: .leading, spacing: Space.s3) {
            if plan != nil {
                WaitingChangeCard(localDate: workout.localDate, dayKey: workout.dayKey) { id in
                    sheet = .link(.review(proposalID: id))
                }
                .equatable()
            }
            if count > 0 {
                WorkoutStats(startedAt: workout.startedAt, progress: progress)
            }
            ForEach(rows) { (row: ExerciseRow) in
                exercise(row.entry, index: row.index, count: count).id(row.id)
            }
            if count > 0 {
                SecondaryButton("Add exercise", systemImage: "plus") { sheet = .picker }
            }
        }
    }

    @ViewBuilder
    func exercise(_ entry: WorkoutProgress.Entry, index: Int, count: Int) -> some View {
        let item = entry.exercise
        let menu = ExerciseMenu(
            hasNote: item.note != nil,
            isFirst: index == 0,
            isLast: index == count - 1,
            canSkip: entry.loggedCount > 0 && !entry.isDone,
            canSwap: entry.loggedCount == 0 || !entry.isDone,
            inProgram: item.slotKey.map { plan?.slotKeys.contains($0) ?? false } ?? false,
            actions: menuActions(item)
        )
        if item.id == open {
            ExerciseCard(
                exercise: item,
                showsLastTime: athlete?.preferences?.showLastTime ?? true,
                menu: menu,
                actions: .init(
                    check: { toggle($0, via: .row) },
                    edit: { sheet = .edit($0, $1) },
                    setOptions: { sheet = .setOptions($0) },
                    addSet: { log.addSet(to: item) },
                    fold: { open = nil },
                    asksRPE: rpeSet,
                    rate: { rate($0) }
                )
            )
            .transition(.opacity)
        } else {
            ExerciseFoldRow(entry: entry) { open = item.id }
                .contextMenu { menu }
                .transition(.opacity)
        }
    }
}

/// One lift in the list with its place, keyed by the exercise so moving a
/// lift keeps its card.
struct ExerciseRow: Identifiable {
    let id: WorkoutExercise.ID
    let index: Int
    let entry: WorkoutProgress.Entry

    static func rows(_ entries: [WorkoutProgress.Entry]) -> [ExerciseRow] {
        entries.indices.map { ExerciseRow(id: entries[$0].exercise.id, index: $0, entry: entries[$0]) }
    }
}
