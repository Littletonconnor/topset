import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Fills cardio already here from a recording of it: heart rate, zones,
    /// climb, splits and a distance it lacks. What the lifter or their AI
    /// said (time, distance, effort, heart rate, notes) stays. With `movesStart`
    /// a workout of only this also takes the recording's start and its Health id.
    /// Returns false when nothing changed.
    @discardableResult
    public func absorb(_ recording: RunEntry, into run: RunSummary, movesStart: Bool) -> Bool {
        guard let workout = workout(run.workoutID),
            let row = workout.orderedExercises.first(where: { $0.exerciseID == run.exerciseID })
        else { return false }
        let before = row.run
        let detail = Self.filled(before, from: recording.detail)
        if detail != before { row.run = detail }
        var changed = detail != before
        if let only = row.orderedSets.first, row.orderedSets.count == 1 {
            if run.metres <= 0, recording.metres > 0 {
                only.distanceM = recording.metres
                changed = true
            }
            if run.seconds == nil, recording.seconds > 0 {
                only.durationS = recording.seconds
                changed = true
            }
        }
        if movesStart, workout.exercises.count == 1 {
            let end = recording.startedAt.addingTimeInterval(run.seconds ?? recording.seconds)
            workout.startedAt = recording.startedAt
            workout.endedAt = end
            for set in row.orderedSets where set.isLogged { set.completedAt = end }
            workout.healthWorkoutID = recording.health?.id ?? workout.healthWorkoutID
            changed = true
        }
        if changed { commit(workout) }
        return changed
    }

    private static func filled(_ own: RunDetailRecord?, from other: RunDetailRecord?) -> RunDetailRecord? {
        guard let other else { return own }
        guard var own else { return other }
        if own.avgBpm == nil {
            own.avgBpm = other.avgBpm
            own.maxBpm = other.maxBpm
        } else if own.maxBpm == nil, let highest = other.maxBpm, highest >= own.avgBpm ?? 0 {
            own.maxBpm = highest
        }
        own.zoneSeconds = own.zoneSeconds ?? other.zoneSeconds
        own.elevationGainM = own.elevationGainM ?? other.elevationGainM
        own.effort = own.effort ?? other.effort
        if own.splits.isEmpty { own.splits = other.splits }
        return own
    }
}
