import Foundation
import SwiftData

extension WorkoutLog {
    /// Records true RPE on a set found by its id, from a screen that isn't the workout.
    /// Returns the lift whose figures need `refigure(_:)`; nil when the set is gone.
    @discardableResult
    public func rate(setID: String, rpe: Double) -> String? {
        var descriptor = FetchDescriptor<WorkoutSet>(predicate: #Predicate { $0.id == setID })
        descriptor.fetchLimit = 1
        guard let set = Diagnostics.attempt({ try context.fetch(descriptor) })?.first, let lift = set.exercise else {
            return nil
        }
        rate(set, rpe: rpe)
        Diagnostics.note("set rated later", area: "strength")
        return lift.exerciseID
    }
}
