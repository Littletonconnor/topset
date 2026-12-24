import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// The runs, walks and other cardio since `since` that ended with no heart
    /// rate, or whose heart rate came in late and may still be filling in.
    /// `late` maps those to the readings they had. One from another app waits
    /// too: a band's readings can reach Health after its workout, and some apps
    /// save none. One typed in or logged by an
    /// AI has no exact start, so it stays out.
    public func runsAwaitingHeart(since: Date, late: [String: Int]) -> [RunSummary] {
        RunQuery.cardio(in: context, since: since).filter {
            !$0.isTimeAssumed && $0.detail != nil && $0.seconds != nil
                && ($0.avgBpm == nil || late[$0.workoutID] != nil)
        }
    }

    /// Adds heart rate that reached Apple Health after the run was saved.
    /// Returns false when the run is gone.
    @discardableResult
    public func addHeart(_ heart: LateHeart, toRun workoutID: String) -> Bool {
        guard let workout = workout(workoutID),
            let row = workout.orderedExercises.first(where: { $0.run != nil }), var detail = row.run
        else { return false }
        detail.avgBpm = heart.avgBpm
        detail.maxBpm = heart.maxBpm
        detail.zoneSeconds = heart.zoneSeconds
        for (index, bpm) in heart.splits.enumerated() where detail.splits.indices.contains(index) {
            detail.splits[index].avgBpm = bpm
        }
        row.run = detail
        commit(workout)
        return true
    }
}
