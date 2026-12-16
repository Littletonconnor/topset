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
        let workouts = (try? context.fetch(descriptor)) ?? []
        return workouts.map { workout in
            let lifts = workout.orderedExercises.compactMap { exercise -> Lift? in
                let sets = exercise.orderedSets.filter { $0.isLogged && $0.type != .warmup }.map(\.input)
                return sets.isEmpty ? nil : Lift(exerciseID: exercise.exerciseID, sets: sets)
            }
            return Session(date: workout.startedAt, weekday: weekday(of: workout.startedAt), lifts: lifts)
        }
    }

    /// True when History makes a program by the same rules the sheet uses,
    /// so the button never opens an empty review. Reads and builds on a
    /// context of its own, off the main actor.
    public static func isPossible(in container: ModelContainer) async -> Bool {
        await Task.detached(priority: .utility) {
            build(sessions(in: ModelContext(container)), goal: .general, experience: .intermediate) != nil
        }.value
    }

    static func weekday(of date: Date, calendar: Calendar = .current) -> Weekday {
        // Calendar counts Sunday as 1.
        let all: [Weekday] = [.sun, .mon, .tue, .wed, .thu, .fri, .sat]
        return all[(calendar.component(.weekday, from: date) - 1 + 7) % 7]
    }
}
