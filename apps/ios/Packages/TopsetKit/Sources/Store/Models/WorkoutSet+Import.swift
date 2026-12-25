import Foundation
import HistoryFiles
import Training

extension WorkoutSet {
    /// A set as another app logged it: done, with nothing planned beforehand.
    convenience init(imported: HistoryFile.LoggedSet, position: Int, at start: Date, offset: Int) {
        let type: SetType = imported.isWarmup ? .warmup : .working
        self.init(position: position, row: Prefill.Row(type: type, loadLb: imported.loadLb, reps: imported.reps))
        rpe = imported.rpe
        completedAt = start.addingTimeInterval(TimeInterval(offset))
        plannedLoadLb = nil
        plannedReps = nil
        createdAt = start
        updatedAt = start
    }
}
