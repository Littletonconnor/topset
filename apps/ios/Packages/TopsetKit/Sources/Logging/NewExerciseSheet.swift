import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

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
            trackings: ExerciseBook.trackingChoices.map { NewExerciseForm.Choice(id: $0.id, title: $0.title) },
            defaults: Self.values(ExerciseBook.defaultDraft),
            usualMuscle: ExerciseBook.usualMuscle(of:),
            usualTracking: ExerciseBook.usualTracking(of:current:),
            guess: { ExerciseBook.guess(for: $0).map(Self.values) },
            drawing: { ExerciseMovement(rawValue: $0.movement)?.drawing ?? "other" },
            onAdd: create
        )
    }

    private func create(_ name: String, _ values: NewExerciseForm.Values) {
        guard let movement = ExerciseMovement(rawValue: values.movement),
            let equipment = ExerciseEquipment(rawValue: values.equipment),
            let tracking = Tracking(rawValue: values.tracking)
        else { return }
        let draft = ExerciseBook.Draft(
            name: name, movement: movement, muscle: values.muscle, equipment: equipment, unilateral: values.oneSide,
            tracking: tracking)
        let exercise = ExerciseBook(context: context).create(draft)
        ExerciseIcon.register(drawing: ExerciseMovement.drawing(forIcon: exercise.icon), for: exercise.id)
        onCreate(exercise)
    }

    private static func values(_ draft: ExerciseBook.Draft) -> NewExerciseForm.Values {
        NewExerciseForm.Values(
            movement: draft.movement.rawValue, muscle: draft.muscle, equipment: draft.equipment.rawValue,
            oneSide: draft.unilateral, tracking: draft.tracking.rawValue)
    }
}
