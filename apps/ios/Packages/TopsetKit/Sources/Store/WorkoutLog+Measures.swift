import Foundation
import Training

extension WorkoutLog {
    /// Changes a hold's time or a carry's or piece's distance. On a logged
    /// set this is an edit and is counted.
    public func measure(_ set: WorkoutSet, durationS: Double?, distanceM: Double?) {
        guard set.durationS != durationS || set.distanceM != distanceM, let workout = set.exercise?.workout else {
            return
        }
        set.durationS = durationS
        set.distanceM = distanceM
        // A hold logged before time had its own field kept it in reps.
        if durationS != nil, let tracking = Catalog.exercise(set.exercise?.exerciseID ?? "")?.tracking,
            tracking == .time || tracking == .weightTime
        {
            set.reps = nil
        }
        if set.isLogged { set.editCount += 1 }
        set.updatedAt = .now
        commit(workout)
    }
}
