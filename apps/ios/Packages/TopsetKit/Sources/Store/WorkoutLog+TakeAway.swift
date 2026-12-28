import Foundation
import SwiftData

/// Workouts deleted elsewhere: on another phone, or logged by the lifter's AI and taken back.
extension WorkoutLog {
    /// Removes finished workouts the server no longer has, and says which went and which lifts were in them, whose
    /// figures need working out again. The one running here stays: finishing it brings it back.
    func takeAway(_ ids: Set<String>) -> (workouts: [String], lifts: Set<String>) {
        let completed = Workout.Status.completed.rawValue
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { ids.contains($0.id) && $0.statusRaw == completed })
        guard let workouts = Diagnostics.attempt({ try context.fetch(descriptor) }), !workouts.isEmpty else {
            return ([], [])
        }
        let gone = workouts.map(\.id)
        let lifts = Set(workouts.flatMap { $0.exercises.map(\.exerciseID) })
        for workout in workouts {
            // Its recording is still in Apple Health, and stays there.
            if let run = RunQuery.run(workout.id, in: context), let seconds = run.seconds {
                SettledCardio.add(run.startedAt, seconds: seconds)
            }
            routes.remove(workoutID: workout.id, defaults: defaults)
            context.delete(workout)
        }
        save()
        return (gone, lifts)
    }
}
