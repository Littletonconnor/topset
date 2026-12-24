import Foundation
import Training

extension ExerciseHistory {
    /// What a lift without an estimated max climbs in, so every lift can answer
    /// "am I getting stronger?": the heaviest set of each session, or the most
    /// reps where no weight is logged.
    public struct Climb: Hashable, Sendable {
        public enum Kind: Hashable, Sendable {
            case topSet, reps
        }

        public let kind: Kind
        /// Oldest first: pounds, or reps.
        public let points: [Point]
    }

    /// The climb from a date on; nil for a lift with an estimate to draw, and
    /// for one where neither weight nor reps alone says stronger: a hold, a
    /// carry, cardio, or a lift done with help.
    public func climb(since start: Date) -> Climb? {
        guard best == nil, !isAssisted else { return nil }
        let light = lightIDs
        let worked = sessions.reversed().filter { !light.contains($0.id) }.compactMap { session in
            let working = session.sets.filter { $0.type.isWork && ($0.reps ?? 0) > 0 }
            let top = working.compactMap(\.loadLb).max().flatMap { $0 > 0 ? $0 : nil }
            return working.isEmpty ? nil : (date: session.date, top: top, reps: working.compactMap(\.reps).max() ?? 0)
        }
        guard let latest = worked.last else { return nil }
        let points: [Point] =
            latest.top == nil
            ? worked.filter { $0.top == nil }.map { Point(date: $0.date, value: Double($0.reps)) }
            : worked.compactMap { session in session.top.map { Point(date: session.date, value: $0) } }
        // One stray estimate among sets too long for one is no line either.
        let estimates = steps(since: .distantPast).count
        guard estimates < 2, points.count > estimates else { return nil }
        return Climb(kind: latest.top == nil ? .reps : .topSet, points: points.filter { $0.date >= start })
    }
}
