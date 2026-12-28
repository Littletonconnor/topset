import Contracts
import Foundation
import Training

extension WorkoutSet {
    /// Writes a logged set another phone sent over this row, id and all.
    func fill(from record: LoggedSetRecord) {
        id = record.id.rawValue
        type = SetType(rawValue: record.type.rawValue) ?? .working
        loadLb = record.loadLb
        loadInDoubt = record.loadInDoubt
        reps = record.reps
        durationS = record.durationS
        distanceM = record.distanceM
        rpe = record.rpe
        completedAt = record.completedAt
        via = Via(rawValue: record.loggedVia.rawValue) ?? .row
        plannedLoadLb = record.planned?.loadLb
        plannedReps = record.planned?.reps
        editCount = record.editCount
        createdAt = record.meta.createdAt
        updatedAt = record.meta.updatedAt
    }

    /// Takes what changed between this phone's copy and the merged one.
    func take(_ record: LoggedSetRecord, over mine: LoggedSetRecord) {
        if record.type != mine.type { type = SetType(rawValue: record.type.rawValue) ?? type }
        if record.loadLb != mine.loadLb { loadLb = record.loadLb }
        if record.loadInDoubt != mine.loadInDoubt { loadInDoubt = record.loadInDoubt }
        if record.reps != mine.reps { reps = record.reps }
        if record.durationS != mine.durationS { durationS = record.durationS }
        if record.distanceM != mine.distanceM { distanceM = record.distanceM }
        if record.rpe != mine.rpe { rpe = record.rpe }
        if record.completedAt != mine.completedAt { completedAt = record.completedAt }
        take(record.editCount, at: \.editCount)
    }
}
