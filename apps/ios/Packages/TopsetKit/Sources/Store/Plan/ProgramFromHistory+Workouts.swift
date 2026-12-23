import Contracts
import Foundation
import SwiftData
import Training

extension ProgramFromHistory {
    /// The newest finished workouts, imported or logged, as the builder reads
    /// them: working sets only, by lift, with the weekday each was done.
    public static func sessions(in context: ModelContext, limit: Int = 40) -> [Session] {
        var descriptor = WorkoutQuery.completed()
        descriptor.fetchLimit = limit
        let workouts = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return workouts.map { workout in
            let lifts = workout.orderedExercises.compactMap { exercise -> Lift? in
                let sets = exercise.orderedSets.filter { $0.isLogged && $0.type.isWork }.map(\.input)
                return sets.isEmpty ? nil : Lift(exerciseID: exercise.exerciseID, sets: sets)
            }
            return Session(date: workout.startedAt, weekday: weekday(of: workout.startedAt), lifts: lifts)
        }
    }

    /// The program the lifter's newest workouts make, or nil with too few,
    /// read and built on a context of its own, off the main actor, so no tap
    /// ever waits on it.
    public static func plan(
        in container: ModelContainer, goal: Goal, experience: Experience,
        rest: (compound: Int, isolation: Int) = (150, 90)
    ) async -> ProgramSpec? {
        await Task.detached(priority: .userInitiated) {
            build(sessions(in: ModelContext(container)), goal: goal, experience: experience, rest: rest)
        }.value
    }

    static func weekday(of date: Date, calendar: Calendar = .current) -> Weekday {
        // Calendar counts Sunday as 1.
        let all: [Weekday] = [.sun, .mon, .tue, .wed, .thu, .fri, .sat]
        return all[(calendar.component(.weekday, from: date) - 1 + 7) % 7]
    }
}
