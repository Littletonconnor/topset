import Foundation

extension ExerciseBook {
    /// The New exercise form's choices, in the schema's words with their titles.
    public static let movementChoices: [(id: String, title: String)] = ExerciseMovement.allCases.map {
        (id: $0.rawValue, title: $0.name)
    }
    public static let muscleChoices: [(id: String, title: String)] = ExerciseMovement.muscles.map {
        (id: $0, title: label($0))
    }
    public static let equipmentChoices: [(id: String, title: String)] = ExerciseEquipment.allCases.map {
        (id: $0.rawValue, title: $0.name)
    }

    /// What the form shows before the lifter types: a barbell squat.
    public static let defaultDraft = Draft(
        name: "", movement: .squat, muscle: ExerciseMovement.squat.muscle, equipment: .barbell, unilateral: false)

    /// The main muscle a movement implies, by the movement's form word.
    public static func usualMuscle(of movement: String) -> String? {
        ExerciseMovement(rawValue: movement)?.muscle
    }

    /// Makes an exercise from the form's words. Nil when a word isn't one the form offers.
    @discardableResult
    public func create(name: String, movement: String, muscle: String, equipment: String, oneSide: Bool)
        -> CatalogExercise?
    {
        guard let movement = ExerciseMovement(rawValue: movement),
            let equipment = ExerciseEquipment(rawValue: equipment),
            ExerciseMovement.muscles.contains(muscle)
        else { return nil }
        return create(
            Draft(name: name, movement: movement, muscle: muscle, equipment: equipment, unilateral: oneSide))
    }

    /// "upper_chest" → "Upper chest".
    private static func label(_ muscle: String) -> String {
        let words = muscle.replacingOccurrences(of: "_", with: " ")
        return words.prefix(1).uppercased() + words.dropFirst()
    }
}
