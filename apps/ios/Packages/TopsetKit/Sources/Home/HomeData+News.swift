import Foundation
import Store
import SwiftData
import Training

/// How far each lift has come, for the news in Your progress: the same number and gain as the lift's row in History.
nonisolated extension HomeData {
    /// A look back and a new best can each take one lift out of the news, so three are read in full.
    private static let newsRead = 3

    /// Reads the lifts the news may name as far back as History does, where Home's own 12 weeks may cut off the
    /// workouts a gain counts from. Most of the month they hold enough, and nothing is read.
    mutating func readNews(in context: ModelContext, now: Date) {
        guard let since = Calendar.current.date(byAdding: .month, value: -LiftNumber.months, to: now),
            let first = firstWorkoutAt, first < workoutsFrom(now)
        else { return }
        var read = 0
        for id in liftRanking where read < Self.newsRead {
            guard var lift = lifts[id], lift.news != nil else { continue }
            read += 1
            guard lift.isCutShort(now: now), let traits = Catalog.exercise(id)?.traits,
                let sets = Self.read({ try context.fetch(WorkoutQuery.sets(of: id)) })
            else { continue }
            lift.read(ExerciseHistory(Self.sessions(sets, since: since), traits: traits), now: now)
            lifts[id] = lift
        }
    }

    private func workoutsFrom(_ now: Date) -> Date { now.addingTimeInterval(-Self.window) }

    private static func sessions(
        _ sets: [WorkoutSet], since: Date
    ) -> [(id: String, date: Date, sets: [SetInput])] {
        var sessions: [String: (id: String, date: Date, sets: [WorkoutSet])] = [:]
        for set in sets where set.isLogged {
            guard let workout = set.exercise?.workout, workout.status == .completed, workout.startedAt >= since
            else { continue }
            sessions[workout.id, default: (workout.id, workout.startedAt, [])].sets.append(set)
        }
        return sessions.values.map { ($0.id, $0.date, $0.sets.counted) }
    }
}

nonisolated extension HomeData.Lift {
    mutating func read(_ history: ExerciseHistory, now: Date) {
        let number = LiftNumber(
            history, bodyweight: Catalog.exercise(exerciseID)?.loadingType == .bodyweight)
        self.number = number
        gain = LiftGain(number, now: now)
    }

    /// Too few workouts by the end of the month a gain counts from to know the weight then: its best of three, and
    /// the two either side that tell a light day.
    fileprivate func isCutShort(now: Date) -> Bool {
        guard let month = LiftGain.months(before: now).first,
            let end = Calendar.current.date(byAdding: .month, value: 1, to: month)
        else { return false }
        let before = number?.line.count { $0.date < end } ?? 0
        return before < LiftNumber.recent + ExerciseHistory.lightNeighbours
    }
}
