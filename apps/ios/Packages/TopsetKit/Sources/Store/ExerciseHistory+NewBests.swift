import Foundation

extension ExerciseHistory {
    /// The workouts that beat every one of the six months before them, as on a day's page and a recap: by est. max,
    /// or by a lift's own figure (its longest hold, its most reps) where it has none. Never the first.
    /// - Parameter value: a workout's own figure, and whether less of it is better.
    public func newBests(_ value: (Session) -> Double?, lessIsBetter: Bool = false) -> Set<String> {
        let hasMax = sessions.contains { $0.e1rmLb != nil }
        let days = sessions.reversed().compactMap { session in
            (hasMax ? session.e1rmLb : value(session).map { lessIsBetter ? -$0 : $0 })
                .map { (id: session.id, date: session.date, value: $0) }
        }
        let reach = Double(TrainingRecap.historyDays) * 86_400
        var from = 0
        var bests: Set<String> = []
        for (index, day) in days.enumerated() {
            while days[from].date < day.date.addingTimeInterval(-reach) { from += 1 }
            if let best = days[from..<index].map(\.value).max(), day.value > best { bests.insert(day.id) }
        }
        return bests
    }
}
