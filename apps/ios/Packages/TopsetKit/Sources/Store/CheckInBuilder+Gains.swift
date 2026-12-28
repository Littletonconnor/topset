import Contracts
import Foundation
import Training

/// The lifts that got better in a week: its best set against the best of the
/// weeks before it.
extension CheckInBuilder {
    /// How far back a week's best set is compared.
    private static let daysBefore = 35
    /// Two sets worth this close are the same.
    private static let sameLb = 0.05

    /// Each lift that went up in the week, the ones with a goal first, then the biggest climb.
    static func gains(
        _ histories: [String: [Exposure]], from first: Date, goals: [String] = []
    ) -> [WeeklyCheckIn.LiftResult] {
        let start = LocalDate.string(for: first)
        let since = LocalDay.adding(-daysBefore, to: start)
        let climbs = histories.compactMap { id, sessions -> (result: WeeklyCheckIn.LiftResult, climb: Double)? in
            guard let exercise = Catalog.exercise(id) else { return nil }
            // A lighter week's weights are light on purpose.
            let counted = sessions.filter { !$0.deload && $0.localDate >= since }
            let best = { (sessions: [Exposure]) in sessions.compactMap { BestSet($0, of: exercise) }.max() }
            guard let was = best(counted.filter { $0.localDate < start }),
                let now = best(counted.filter { $0.localDate >= start }),
                now.isLoaded == was.isLoaded, now.worth > was.worth + sameLb, now.set.loadLb >= was.set.loadLb
            else { return nil }
            let result = WeeklyCheckIn.LiftResult(exerciseID: id, name: exercise.name, start: was.set, now: now.set)
            return (result, now.worth / was.worth)
        }
        return climbs.sorted { first, second in
            let (one, two) = (goals.contains(first.result.id), goals.contains(second.result.id))
            guard one == two else { return one }
            return first.climb == second.climb ? first.result.name < second.result.name : first.climb > second.climb
        }.map(\.result)
    }

    /// A session's best set: by estimated max, or by reps for a lift with no weight on it.
    private struct BestSet: Comparable {
        let set: GoalSet
        let worth: Double
        let isLoaded: Bool

        init?(_ session: Exposure, of exercise: CatalogExercise) {
            let work = session.sets.filter(\.type.isWork)
            if let best = E1RM.best(work, tracking: exercise.tracking, loadingType: exercise.loadingType),
                let reps = work[best.setIndex].reps, let load = work[best.setIndex].loadLb, load > 0
            {
                set = GoalSet(loadLb: load, reps: reps)
                worth = best.e1rmLb
                isLoaded = true
            } else if [.reps, .weightReps].contains(exercise.tracking),
                let reps = work.filter({ ($0.loadLb ?? 0) == 0 }).compactMap(\.reps).max(), reps > 0
            {
                set = GoalSet(loadLb: 0, reps: reps)
                worth = Double(reps)
                isLoaded = false
            } else {
                return nil
            }
        }

        static func < (one: BestSet, two: BestSet) -> Bool {
            one.isLoaded == two.isLoaded ? one.worth < two.worth : !one.isLoaded
        }
    }
}
