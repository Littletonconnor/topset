import Contracts
import Foundation
import SwiftData
import Training

extension ProgramFromHistory {
    /// The newest finished workouts, imported or logged, as the builder reads
    /// them: working sets only, by lift, with the weekday each was done.
    @MainActor
    public static func sessions(in context: ModelContext, limit: Int = 40) -> [Session] {
        var descriptor = WorkoutQuery.completed()
        descriptor.fetchLimit = limit
        let workouts = (try? context.fetch(descriptor)) ?? []
        return workouts.map { workout in
            let lifts = workout.orderedExercises.compactMap { exercise -> Lift? in
                let sets = exercise.orderedSets.filter { $0.isLogged && $0.type != .warmup }.map(\.input)
                return sets.isEmpty ? nil : Lift(exerciseID: exercise.exerciseID, sets: sets)
            }
            return Session(date: workout.startedAt, weekday: weekday(of: workout.startedAt), lifts: lifts)
        }
    }

    /// True once History has enough workouts to make a program from.
    @MainActor
    public static func isPossible(in context: ModelContext) -> Bool {
        var descriptor = WorkoutQuery.completed()
        descriptor.fetchLimit = minSessions
        return ((try? context.fetchCount(descriptor)) ?? 0) >= minSessions
    }

    static func weekday(of date: Date, calendar: Calendar = .current) -> Weekday {
        // Calendar counts Sunday as 1.
        let all: [Weekday] = [.sun, .mon, .tue, .wed, .thu, .fri, .sat]
        return all[(calendar.component(.weekday, from: date) - 1 + 7) % 7]
    }
}
