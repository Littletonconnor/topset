import Foundation

/// How far the one goal on Today is: a lift's set or max, or a body weight,
/// against its target.
nonisolated struct GoalProgress: Equatable, Sendable {
    /// Where it was set, and so where a tap opens it.
    enum Source: Equatable, Sendable {
        /// One of the running program's goals.
        case program
        /// Body's weight goal.
        case weight
        /// One the lifter took from their AI, or set in an older version.
        case own
    }

    /// Where the number stood on a day.
    struct Point: Equatable, Sendable {
        let date: Date
        let pounds: Double
    }

    /// How far the number has moved since the goal was set.
    struct Change: Equatable, Sendable {
        /// Below zero when it went down.
        let pounds: Double
        let since: Date
    }

    let source: Source
    /// "Deadlift", "Body weight".
    let name: String
    let currentLb: Double?
    let targetLb: Double
    let reached: Bool
    /// The lift's catalog slug; nil for body weight.
    var exerciseID: String?
    /// The reps the target is for; nil for a max or a body weight.
    var reps: Int?
    var change: Change?

    var isBodyweight: Bool { exerciseID == nil }

    /// How much of the target is still missing, 0 to 1; all of it before there is a number.
    var left: Double {
        guard let currentLb, targetLb > 0 else { return 1 }
        return max(0, 1 - currentLb / targetLb)
    }

    /// From where the number stood when the goal was set, or the first one after.
    static func change(_ line: [Point], since created: Date) -> Change? {
        guard let start = line.last(where: { $0.date <= created }) ?? line.first, let end = line.last,
            end.date > start.date
        else { return nil }
        return Change(pounds: end.pounds - start.pounds, since: start.date)
    }
}
