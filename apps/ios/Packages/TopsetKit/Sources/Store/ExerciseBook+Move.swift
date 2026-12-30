import Training

/// A HIIT workout's move the catalog doesn't have, made from its name alone.
extension ExerciseBook {
    /// What the name says about it: the closest movement and any equipment it names, else a bodyweight move.
    /// Anything counted by distance is counted in reps, since a round is done on the spot.
    public nonisolated static func moveDraft(_ name: String) -> Draft {
        let movement = ExerciseMovement.guess(from: " " + SearchKey.words(name).joined(separator: " ") + " ")
        let plain = Draft(
            name: name, movement: movement, muscle: movement.muscle, equipment: .bodyweight, unilateral: false,
            tracking: .reps)
        var draft = guess(for: name) ?? plain
        if draft.tracking == .distanceTime || draft.tracking == .weightDistance {
            draft.tracking = draft.equipment.tracking
        }
        return draft
    }

    /// The exercise a draft would make, to show before it is kept.
    public nonisolated static func unsaved(_ draft: Draft) -> CatalogExercise {
        CatalogExercise(
            id: "", name: draft.name, primaryMuscles: [draft.muscle],
            equipment: [draft.equipment.schema.equipment], loadingType: draft.loadingType,
            mechanic: draft.movement.mechanic, laterality: draft.unilateral ? .unilateral : .bilateral,
            tracking: draft.tracking, icon: draft.movement.pattern.icon)
    }
}
