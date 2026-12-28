import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// What a finished workout showed, worked out again for lifts whose sets
    /// were rated from its summary: their next targets, bests and figures.
    /// Each lift starts from where it stood before the workout, so any number
    /// of ratings, or one taken back, reads as if it had been there at Finish.
    public func refigure(_ result: WorkoutResult, of workout: Workout, for lifts: Set<String>) async -> WorkoutResult {
        // The whole history is read off the main thread; the lifts are worked out here.
        let whole = await ExerciseBests.load(for: lifts, from: context.container)
        guard !workout.isGone else { return result }
        let done = workout.orderedExercises.filter { $0.sets.contains(where: \.isLogged) }
        guard done.map(\.exerciseID) == result.nextTimes.map(\.exerciseID) else {
            // A lift was taken out of the workout since: its figures still move, and the summary stays.
            await refigure(lifts)
            return result
        }
        let reading = readingOnce()
        let loading = reading.loadingSettings(before: workout.startedAt)
        var rated = result
        rated.bests.removeAll { lifts.contains($0.exerciseID) }
        var started: Set<String> = []
        for (index, exercise) in done.enumerated() where lifts.contains(exercise.exerciseID) {
            if started.insert(exercise.exerciseID).inserted {
                reading.stats(of: exercise.exerciseID)?.goBack(before: result.nextTimes[index])
            }
            let outcome = reading.progress(exercise, in: workout, loading: loading)
            if let best = outcome.best {
                rated.bests.append(
                    .init(
                        exerciseID: exercise.exerciseID, name: exercise.name, best: best,
                        previousLb: outcome.previousBestLb))
            }
            rated.nextTimes[index] = outcome.next
        }
        for id in started.sorted() { reading.stats(of: id)?.replaceBest(whole[id]) }
        let order = done.map(\.exerciseID)
        rated.bests.sort { (order.firstIndex(of: $0.exerciseID) ?? 0) < (order.firstIndex(of: $1.exerciseID) ?? 0) }
        rated.figures = WorkoutQuery.figures(of: workout)
        save()
        let changed = percentNextTimes(
            rated.nextTimes.filter { lifts.contains($0.exerciseID) }, after: workout, at: .now)
        for (index, next) in zip(rated.nextTimes.indices.filter { lifts.contains(order[$0]) }, changed) {
            rated.nextTimes[index] = next
        }
        return rated
    }
}

extension ExerciseStats {
    /// The best and last time the lift had when the workout began.
    fileprivate func goBack(before next: WorkoutResult.NextTime) {
        bestE1RMLb = next.previousBestLb
        lastSets = next.lastTime
    }

    /// Takes the best of the lift's whole history in place of the one held; a lift with none keeps its own.
    fileprivate func replaceBest(_ best: ExerciseBest?) {
        guard let best else { return }
        bestE1RMLb = nil
        keep(best)
    }
}
