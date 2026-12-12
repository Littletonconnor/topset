import Contracts
import Store
import Training

/// This week in two numbers, from logged sets alone: workouts done against
/// the program's days, and working sets done against its sets. Works with no
/// Health and no AI.
struct WeekTally: Equatable {
    let workouts: Int
    let plannedWorkouts: Int?
    let sets: Int
    let plannedSets: Int?

    init(workouts: Int, sets: Int, program: ProgramSpec?) {
        self.workouts = workouts
        self.sets = sets
        let days = program?.days.filter { $0.weekday != nil }
        plannedWorkouts = days.map(\.count)
        plannedSets = days.map { $0.reduce(0) { $0 + PlanText.sets(in: $1) } }
    }

    /// Workouts finished this week and their logged working sets.
    init(_ workouts: [Workout], program: ProgramSpec?) {
        let sets = workouts.reduce(0) { total, workout in
            total + workout.exercises.reduce(0) { $0 + $1.sets.count { $0.isLogged && $0.type == .working } }
        }
        self.init(workouts: workouts.count, sets: sets, program: program)
    }
}
