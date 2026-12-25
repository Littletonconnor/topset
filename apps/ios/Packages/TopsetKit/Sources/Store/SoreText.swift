import Foundation
import Training

/// A sore lift in words: where it hurts, what to do now, and the way back.
public enum SoreText {
    /// "Shoulder", or the muscle the lift works: "Chest".
    public static func title(_ spot: SoreSpot, muscle: String?) -> String {
        switch spot {
        case .shoulder: String(localized: "Shoulder")
        case .elbow: String(localized: "Elbow")
        case .wrist: String(localized: "Wrist")
        case .lowerBack: String(localized: "Lower back")
        case .hip: String(localized: "Hip")
        case .knee: String(localized: "Knee")
        case .ankle: String(localized: "Ankle")
        case .neck: String(localized: "Neck")
        case .muscle: muscle ?? String(localized: "Muscle")
        }
    }

    /// The muscle a lift works as a lifter names it: "Chest" for the upper chest too.
    public static func muscle(_ exercise: CatalogExercise) -> String? {
        guard let main = exercise.primaryMuscles.first else { return nil }
        if main == Muscle.upperChest.rawValue { return String(localized: "Chest") }
        let words = main.replacing("_", with: " ")
        return words.prefix(1).uppercased() + words.dropFirst()
    }

    /// When to stop training it and see someone. A chest that feels tight may not be the muscle.
    public static func warning(_ answer: SoreAnswer, exercise: CatalogExercise) -> String {
        if answer.spot == .muscle, exercise.primaryMuscles.first.flatMap(Muscle.init(rawValue:))?.group == .chest {
            return String(localized: "Chest tight or heavy, or short of breath? Stop training and call for help now.")
        }
        if answer.isAgain {
            return String(localized: "It has hurt before. See a doctor or physical therapist before going heavy.")
        }
        return String(
            localized: "Sharp pain at rest, swelling or numbness? Stop, and see a doctor before you train it again.")
    }

    /// "Shoulder feeling better?"
    public static func question(_ lift: SoreLift) -> String {
        let spot = title(lift.spot, muscle: Catalog.exercise(lift.id).flatMap(muscle))
        return String(localized: "\(spot) feeling better?")
    }

    /// "Your way back to 195 lb".
    public static func wayBack(_ lift: SoreLift) -> String {
        guard let load = lift.loadLb, load > 0 else { return String(localized: "Your way back") }
        return String(localized: "Your way back to \(loadLabel(load))")
    }

    public static func held(_ name: String) -> String { String(localized: "\(name) is on hold") }
}
