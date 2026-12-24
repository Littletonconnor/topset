import Foundation
import Store

/// The latest workout with a lift: its day and its sets, one line per weight.
nonisolated struct LastTime: Hashable, Sendable {
    let date: Date
    let line: SetLine

    /// - Parameter exerciseID: reads a hold's, carry's or cardio's sets in their own figures.
    init?(_ history: ExerciseHistory, exerciseID: String) {
        guard let latest = history.sessions.first else { return nil }
        date = latest.date
        line = SetLine(latest.sets, columns: DaySummary.measuredColumns(exerciseID, sets: latest.sets))
    }
}
