import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Works an exercise's figures out again from every finished workout on
    /// the phone: the next target from the latest one, the best e1RM from all.
    /// Runs after workouts arrive or leave in bulk (an import, or its undo).
    func rebuildStats(for exerciseIDs: Set<String>) {
        let loading = LoadingSettings(athlete: Profile(context: context).current(), nearFailure: nearFailureSessions())
        for id in exerciseIDs {
            let existing = ExerciseStatsQuery.stats(for: id, in: context)
            let history = ExerciseStatsQuery.exposures(of: id, before: .distantFuture, in: context, limit: .max)
            guard let latest = history.first, let workout = latest.workout else {
                if let existing { context.delete(existing) }
                continue
            }
            existing?.reset()
            _ = progress(latest, in: workout, loading: loading)
            guard let stats = ExerciseStatsQuery.stats(for: id, in: context),
                let traits = Catalog.exercise(id)?.traits
            else { continue }
            for earlier in history.dropFirst() {
                let sets = earlier.orderedSets.filter(\.isLogged).map(\.input)
                recordBest(sets, traits: traits, on: stats, at: earlier.workout?.startedAt ?? workout.startedAt)
            }
        }
    }
}
