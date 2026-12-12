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
    public nonisolated static func usualMuscle(of movement: String) -> String? {
        ExerciseMovement(rawValue: movement)?.muscle
    }

    /// "upper_chest" → "Upper chest".
    private nonisolated static func label(_ muscle: String) -> String {
        let words = muscle.replacingOccurrences(of: "_", with: " ")
        return words.prefix(1).uppercased() + words.dropFirst()
    }
}
