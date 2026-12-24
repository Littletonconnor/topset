import Foundation
import Training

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

    /// Every way a set can be logged, named as the exercise picker labels it.
    public static let trackingChoices: [(id: String, title: String)] = {
        let titled: [(Tracking, String)] = [
            (.weightReps, String(localized: "Weight and reps")), (.reps, String(localized: "Reps")),
            (.assistedReps, String(localized: "Assisted")), (.time, String(localized: "Hold")),
            (.weightTime, String(localized: "Weighted hold")), (.weightDistance, String(localized: "Carry")),
            (.distanceTime, String(localized: "Distance and time")),
        ]
        return titled.map { (id: $0.0.rawValue, title: $0.1) }
    }()

    /// The way of logging after the lifter picks new equipment: weight and
    /// reps or reps alone follow the equipment; any other choice stays.
    public nonisolated static func usualTracking(of equipment: String, current: String) -> String {
        guard current == Tracking.weightReps.rawValue || current == Tracking.reps.rawValue,
            let picked = ExerciseEquipment(rawValue: equipment)
        else { return current }
        return picked.tracking.rawValue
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
