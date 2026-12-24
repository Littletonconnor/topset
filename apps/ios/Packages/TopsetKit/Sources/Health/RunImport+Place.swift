import HealthKit
import Store
import Training

// Which exercise a Health workout becomes: its kind, and whether it was indoors.
extension RunImport {
    /// Where a workout happened, as far as its recording says.
    enum Place {
        case indoors, outdoors, openWater

        /// - Parameter said: what the recording says; one that doesn't, with no distance, is a class.
        init(said: Place?, metres: Double) {
            self = said ?? (metres <= 0 ? .indoors : .outdoors)
        }

        init(_ workout: HKWorkout, metres: Double) {
            let water = workout.metadata?[HKMetadataKeySwimmingLocationType] as? Int
            let indoor = workout.metadata?[HKMetadataKeyIndoorWorkout] as? Bool
            // Rowing is on a machine unless the recording says otherwise.
            let usual: Place? = workout.workoutActivityType == .rowing ? .indoors : nil
            let said: Place? = indoor.map { $0 ? Place.indoors : .outdoors } ?? usual
            self.init(
                said: water == HKWorkoutSwimmingLocationType.openWater.rawValue ? .openWater : said, metres: metres)
        }
    }

    /// The catalog exercise a Health workout is saved as.
    static func exerciseID(_ type: HKWorkoutActivityType, place: Place) -> String {
        let indoors = place == .indoors
        return switch type {
        case .walking: indoors ? RunExercises.treadmillWalk : RunExercises.walk
        case .hiking: RunExercises.hike
        case .cycling: indoors ? "spin-bike" : "outdoor-cycling"
        case .handCycling: "upper-body-ergometer"
        case .rowing: place == .outdoors ? "outdoor-rowing" : "rowing-machine"
        case .elliptical: "elliptical"
        case .stairClimbing, .stairs: "stair-climber"
        case .stepTraining: "step-aerobics"
        case .swimming: place == .openWater ? "open-water-swim" : "swimming"
        case .highIntensityIntervalTraining: "hiit-class"
        case .cardioDance, .socialDance: "dance-class"
        case .boxing, .kickboxing: "heavy-bag"
        case .jumpRope: "jump-rope"
        case .crossCountrySkiing: "cross-country-skiing"
        case .mixedCardio: "mixed-cardio"
        default: indoors ? RunExercises.treadmill : RunExercises.outdoor
        }
    }
}
