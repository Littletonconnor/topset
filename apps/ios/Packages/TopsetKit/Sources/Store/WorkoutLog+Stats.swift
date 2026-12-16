import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Works an exercise's figures out again from every finished workout on
    /// the phone: the next target from the latest one, the best e1RM from all.
    /// Runs after workouts arrive or leave in bulk (an import, or its undo).
    func rebuildStats(for exerciseIDs: Set<String>) {
        rebuildStats(for: exerciseIDs, bests: ExerciseBests.find(for: exerciseIDs, in: context))
    }

    /// The same, with each lift's best already read off the main thread
    /// (`ExerciseBests`), so the work here stays the same size however long
    /// the history: the latest workout, and the few before it the
    /// progression rule judges.
    func rebuildStats(for exerciseIDs: Set<String>, bests: [String: ExerciseBest]) {
        let loading = LoadingSettings(athlete: Profile(context: context).current(), nearFailure: nearFailureSessions())
        for id in exerciseIDs {
            let existing = ExerciseStatsQuery.stats(for: id, in: context)
            let latestOnly = ExerciseStatsQuery.exposures(of: id, before: .distantFuture, in: context, limit: 1)
            guard let latest = latestOnly.first, let workout = latest.workout else {
                if let existing { context.delete(existing) }
                continue
            }
            existing?.reset()
            _ = progress(latest, in: workout, loading: loading)
            ExerciseStatsQuery.stats(for: id, in: context)?.keep(bests[id])
        }
    }
}
