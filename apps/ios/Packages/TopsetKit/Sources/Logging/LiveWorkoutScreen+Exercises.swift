import DesignSystem
import Store
import SwiftUI

/// One exercise on the live workout's page: the open card for the lift
/// you're on, a folded line for the rest, each with the same ⋯ menu.
extension LiveWorkoutScreen {
    /// One lift in the list, with the id the list scrolls to. A function of
    /// its own so the body's ForEach type-checks quickly.
    func row(_ pair: (offset: Int, element: WorkoutProgress.Entry), count: Int) -> some View {
        exercise(pair.element, index: pair.offset, count: count)
            .id(pair.element.exercise.id)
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
