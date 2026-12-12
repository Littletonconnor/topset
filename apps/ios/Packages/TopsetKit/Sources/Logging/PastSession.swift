import Foundation
import Store
import Training

/// One earlier time an exercise was done, as the workout page lists it:
/// "Mon Dec 7 · RPE 8–9", "230 × 6 · 6 · 5 · 5", "max 268".
struct PastSession: Identifiable, Hashable {
    let id: String
    let date: Date
    let sets: String
    let effort: String?
    /// "max 268": the session's best estimated one-rep max, in pounds.
    let max: String?

    /// The last `limit` sessions before `date`, newest first, from the
    /// history `ExerciseHistoryQuery` reads off the main actor.
    static func recent(from history: ExerciseHistory, before date: Date, limit: Int = 3) -> [PastSession] {
        let found = history.sessions.lazy.filter { $0.date < date }.compactMap { session -> PastSession? in
            let sets = session.sets.filter { $0.type != .warmup }
            guard let line = ExerciseReadout.line(sets) else { return nil }
            return PastSession(
                id: session.id, date: session.date, sets: line, effort: ExerciseReadout.effort(sets),
                max: session.e1rmLb.map { "max \(Int($0.rounded()))" })
        }
        return Array(found.prefix(limit))
    }
}
