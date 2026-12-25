import DesignSystem
import Store
import SwiftUI

extension LiveWorkoutScreen {
    /// Holds a lift that hurts: the easier one opens in its place, or the next
    /// lift when it stops for today. Undo takes the lift off hold and puts the
    /// program back; the sets already moved stay with the easier lift.
    func hold(_ exercise: WorkoutExercise, _ answer: SoreAnswer) {
        let (id, name) = (exercise.exerciseID, exercise.name)
        let before = SoreLift.find(id)
        let wasOpen = exercise.id == open
        let held = Motion.animate(.layout) {
            log.hold(exercise, answer, plan: exercise.slotKey == nil ? nil : plan)
        }
        if wasOpen { open = held.added?.id ?? WorkoutProgress(workout).opening }
        if held.change != nil { loadPlan() }
        guard held.added != nil else { return }
        toast = .undo(SoreText.held(name)) { [context] in
            SoreLift.undo(id, before: before)
            guard let change = held.change else { return }
            ProgramBook(context: context).undo(change)
            loadPlan()
        }
    }
}
