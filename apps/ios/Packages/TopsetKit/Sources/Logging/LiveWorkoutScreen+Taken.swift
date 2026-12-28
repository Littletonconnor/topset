import DesignSystem
import Store
import SwiftUI

/// The lifts that keep being taken on this weekday: noted when one is swapped
/// before its first set, and answered with another to do first.
extension LiveWorkoutScreen {
    @ViewBuilder
    func takenLiftNotice(for lift: WorkoutExercise) -> some View {
        if let next = TakenLiftNotice.next(after: lift, in: workout, oftenTaken: oftenTaken) {
            TakenLiftNotice(lift: lift, next: next, day: workout.startedAt, isFirst: !hasLogged) {
                doFirst(next, before: lift)
            }
        }
    }

    /// Puts `next` before a lift that is likely taken and opens it, with the way back in a toast.
    private func doFirst(_ next: WorkoutExercise, before lift: WorkoutExercise) {
        let blocks = workout.blocks
        let after = blocks.firstIndex { block in block.contains { $0.id == next.id } }
            .flatMap { blocks.indices.contains($0 + 1) ? blocks[$0 + 1].first : nil }
        moveRow(next.id, before: lift)
        open = next.id
        Diagnostics.note("taken lift moved later", area: "workout")
        // By id: any of the three may be removed before Undo is tapped.
        let (moved, place, opened) = (next.id, after?.id, lift.id)
        toast = .undo(String(localized: "\(next.name) first")) {
            moveRow(moved, before: workout.exercises.first { $0.id == place })
            if workout.exercises.contains(where: { $0.id == opened }) { open = opened }
        }
    }
}
