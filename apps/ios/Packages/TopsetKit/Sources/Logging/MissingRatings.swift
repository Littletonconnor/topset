import Contracts
import Foundation
import Store
import Training

/// The sets of a finished workout still without the effort the lifter
/// chose to be asked for, and how the summary offers to add them.
enum MissingRatings {
    /// In workout order. A max day's attempts were rated as they were made, so they are left out.
    static func sets(in workout: Workout, athlete: Athlete?, attempts: Set<String> = []) -> [WorkoutSet] {
        workout.orderedExercises.filter { !attempts.contains($0.exerciseID) }.flatMap(\.orderedSets).filter { set in
            set.isLogged && set.rpe == nil && RestPolicy.asksForRPE(after: set, athlete: athlete)
        }
    }

    /// "Add RPE to 2 sets", "Add reps left to 1 set".
    static func title(_ count: Int, effort: EffortScale) -> String {
        count == 1
            ? String(localized: "\(effort.ask) to 1 set") : String(localized: "\(effort.ask) to \(count) sets")
    }

    /// What rating them gets the lifter; nil when their weights stay where they set them.
    static func why(for athlete: Athlete?) -> String? {
        guard athlete?.preferences?.progression != .fixed else { return nil }
        return String(localized: "Rated sets make your next weights fit better.")
    }

    /// "Set 4", as the workout counted it.
    static func place(of set: WorkoutSet) -> String {
        WorkoutProgress.title(ofLabel: WorkoutProgress.label(of: set, in: set.exercise?.orderedSets ?? [set]))
    }
}
