import Store
import SwiftUI

extension LiveWorkoutScreen {
    /// A lift's note. The pinned note shows when the lift has no note of its
    /// own this workout, or when its line under the name was tapped.
    func noteSheet(_ exercise: WorkoutExercise, editingPin: Bool) -> some View {
        let pinned = athlete?.pinnedNote(for: exercise.exerciseID)
        let showsPin = pinned != nil && (editingPin || exercise.note == nil)
        return NoteSheet(
            initial: (showsPin ? pinned : exercise.note) ?? "", exerciseID: exercise.exerciseID,
            prompt: String(localized: "How did \(exercise.name) feel?"),
            title: exercise.name,
            showsSwitch: athlete != nil,
            everyTime: showsPin
        ) { text, everyTime in
            log.saveNote(text, everyTime: everyTime, on: exercise, editingPin: showsPin)
        }
    }

    /// The lift's note for every workout, shown under its name; tap to edit.
    func pinnedLine(for lift: WorkoutExercise) -> LiftPage.Pinned? {
        athlete?.pinnedNote(for: lift.exerciseID).map { text in
            LiftPage.Pinned(text: text) { sheet = .pinnedNote(lift) }
        }
    }
}
