import DesignSystem
import Store
import SwiftData
import SwiftUI

/// "New exercise" mid-workout, for a lift search doesn't find: the same form
/// as the program chooser's, filled in from the typed name, so volume,
/// progression and the weight step treat it like any catalog exercise.
struct NewExerciseSheet: View {
    let name: String
    let onCreate: (CatalogExercise) -> Void

    @Environment(\.modelContext) private var context

    init(name: String, onCreate: @escaping (CatalogExercise) -> Void) {
        self.name = name
        self.onCreate = onCreate
    }

    var body: some View {
        NewExerciseForm(
            name: name,
            movements: ExerciseBook.movementChoices.map { NewExerciseForm.Choice(id: $0.id, title: $0.title) },
            muscles: ExerciseBook.muscleChoices.map { NewExerciseForm.Choice(id: $0.id, title: $0.title) },
            equipment: ExerciseBook.equipmentChoices.map { NewExerciseForm.Choice(id: $0.id, title: $0.title) },
            defaults: Self.values(ExerciseBook.defaultDraft),
            usualMuscle: ExerciseBook.usualMuscle(of:),
            guess: { ExerciseBook.Draft.guess(for: $0).map(Self.values) },
            onAdd: create
        )
    }

    private func create(_ name: String, _ values: NewExerciseForm.Values) {
        let made = ExerciseBook(context: context).create(
            name: name, movement: values.movement, muscle: values.muscle, equipment: values.equipment,
            oneSide: values.oneSide)
        guard let exercise = made else { return }
        ExerciseIcon.register(drawing: ExerciseMovement.drawing(forIcon: exercise.icon), for: exercise.id)
        onCreate(exercise)
    }

    private static func values(_ draft: ExerciseBook.Draft) -> NewExerciseForm.Values {
        NewExerciseForm.Values(
            movement: draft.movement.rawValue, muscle: draft.muscle, equipment: draft.equipment.rawValue,
            oneSide: draft.unilateral)
    }
}
