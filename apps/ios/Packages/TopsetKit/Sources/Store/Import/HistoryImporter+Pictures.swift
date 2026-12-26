import Foundation
import HistoryFiles
import Training

extension HistoryImporter {
    /// The workouts in the text of some pictures, for the lifter to check. A
    /// bare number is in the lifter's own unit.
    public func read(_ pictures: [[PictureText]], preferred: WeightUnit = .current) async -> PictureLog {
        let known = knownExercises
        let log = await Task.detached(priority: .userInitiated) {
            let match = ExerciseMatch.of(known)
            let reader = PictureReader(unit: preferred == .kilograms ? .kilograms : .pounds) {
                match.classify($0).band != .none
            }
            return reader.read(pictures)
        }.value
        Diagnostics.note(
            "pictures read", area: "import",
            [
                "pictures": .int(pictures.count), "workouts": .int(log.workouts.count),
                "unsure": .int(log.unsureSets),
            ])
        return log
    }

    /// Brings checked pictures in like a file, with the same Undo.
    public func bringIn(_ log: PictureLog) async -> Arrival {
        let file = log.historyFile()
        guard !file.workouts.isEmpty else { return .noSetsInPictures }
        guard let batch = await importInBackground(file, fileName: "") else {
            return .alreadyHere(workouts: file.workouts.count, from: .pictures)
        }
        return .added(Added(batchID: batch.id, workouts: batch.workoutCount))
    }
}
