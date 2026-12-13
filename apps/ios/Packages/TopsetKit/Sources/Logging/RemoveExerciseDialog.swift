import Store
import SwiftUI

/// Remove from today, and from the program when it fills a slot; Skip when
/// some sets are logged.
struct RemoveExerciseDialog: ViewModifier {
    struct Actions {
        let cancel: () -> Void
        let remove: (WorkoutExercise) -> Void
        let removeFromProgram: (WorkoutExercise) -> Void
        let skip: (WorkoutExercise) -> Void
    }

    let exercise: WorkoutExercise?
    let message: String
    let canRemoveFromProgram: Bool
    let actions: Actions

    func body(content: Content) -> some View {
        content.confirmationDialog(
            Text(exercise.map { "Remove \($0.name)?" } ?? ""),
            isPresented: Binding(get: { exercise != nil }, set: { if !$0 { actions.cancel() } }),
            titleVisibility: .visible,
            presenting: exercise
        ) { exercise in
            Button("Remove from today", role: .destructive) { actions.remove(exercise) }
            if canRemoveFromProgram {
                Button("Remove from today and the program", role: .destructive) { actions.removeFromProgram(exercise) }
            }
            if exercise.sets.contains(where: \.isLogged) {
                Button("Skip, keep the logged sets") { actions.skip(exercise) }
            }
        } message: { _ in
            Text(message)
        }
    }
}
