import Foundation
import Store
import Training

/// What a lift's page shows above its sessions, worked out once from the
/// history: last time's sets, the heaviest weight at each rep count, and
/// strength as a range until there are sessions enough for a line. Plain
/// values, so every state from one session to years is tested without a
/// screen.
nonisolated struct LiftPageFigures: Hashable, Sendable {
    /// The latest session: its sets one line per weight, and what moved since the one before.
    nonisolated struct LastTime: Hashable, Sendable {
        let date: Date
        let line: SetLine
        /// Nil for the first session, which has nothing to compare.
        let change: SessionChange?
        let before: Date?
    }

    /// The heaviest weight done for exactly `reps`.
    nonisolated struct RepRecord: Hashable, Identifiable, Sendable {
        let reps: Int
        let loadLb: Double
        let date: Date
        /// Set in the latest session: a gold dot.
        let isNew: Bool
        var id: Int { reps }
    }

    /// Strength, in the one form the sessions can honestly back.
    nonisolated enum Strength: Hashable, Sendable {
        /// Too few sessions for a line, or Topset still learning the lift:
        /// the estimate and the range it is likely in.
        case range(aboutLb: Double, lowLb: Double, highLb: Double)
        /// One or two sessions of a lift Topset already knows: the latest estimate.
        case about(Double)
        /// Three sessions or more: the chart card.
        case line
        /// No set gives an estimate, so the heaviest set or the most reps are
        /// followed: bodyweight reps, or sets too long for one.
        case climb(ExerciseHistory.Climb.Kind)
        /// Nothing to follow: no sessions, or a lift done with help and no body weight.
        case noEstimate
    }

    /// Sessions the strength line needs before it draws.
    static let lineFrom = 3

    let lastTime: LastTime?
    let records: [RepRecord]
    let strength: Strength
    /// The first weight and the heaviest since, for the same reps.
    let thenAndNow: ThenAndNow?

    /// - Parameter exerciseID: reads a hold's, carry's or cardio's sets in their own figures.
    init(_ history: ExerciseHistory, exerciseID: String = "", calibration: Calibration?) {
        let sessions = history.sessions
        if let latest = sessions.first {
            // A light session (warm-ups alone) is no fair comparison.
            let light = history.lightIDs
            let before = sessions.dropFirst().first { !light.contains($0.id) }
            let columns = DaySummary.measuredColumns(exerciseID, sets: latest.sets)
            lastTime = LastTime(
                date: latest.date, line: SetLine(latest.sets, columns: columns),
                change: before.map { SessionChange.between(latest.sets, $0.sets) }, before: before?.date)
        } else {
            lastTime = nil
        }
        thenAndNow = ThenAndNow(history)
        let newest = sessions.first?.date
        records = history.records().compactMap { row in
            guard row.isExact, let best = row.best else { return nil }
            return RepRecord(reps: row.reps, loadLb: best.loadLb, date: best.day, isNew: best.day == newest)
        }
        let settling = calibration.flatMap {
            $0.state == .calibrated ? nil : Settling(e1rmLb: $0.e1rmLb, spread: $0.spread)
        }
        strength =
            history.climb(since: .distantPast).map { .climb($0.kind) }
            ?? Self.strength(history.steps(since: .distantPast), settling: settling)
    }

    /// Topset's estimate of a lift it is still learning, and its spread: 0.06 is ±6%.
    nonisolated struct Settling: Hashable, Sendable {
        let e1rmLb: Double
        let spread: Double
    }

    static func strength(_ steps: [ExerciseHistory.Step], settling: Settling?) -> Strength {
        guard let latest = steps.last else { return .noEstimate }
        if steps.count >= lineFrom { return .line }
        if let settling, settling.spread > 0 {
            return .range(
                aboutLb: settling.e1rmLb, lowLb: settling.e1rmLb * (1 - settling.spread),
                highLb: settling.e1rmLb * (1 + settling.spread))
        }
        return .about(latest.e1rmLb)
    }

    /// "Likely 306 to 346 lb. It narrows as you log."
    static func rangeText(lowLb: Double, highLb: Double) -> String {
        "Likely \(loadText(lowLb, whole: true)) to \(loadLabel(highLb, whole: true)). It narrows as you log."
    }

    /// "8 reps at 265 would be a new best. Your best for 8 is 225." when a
    /// planned set beats the heaviest weight done for that many reps; nil
    /// when it doesn't, or the count has never been done.
    static func recordLine(loadLb: Double, reps: Int, records: [RepRecord]) -> String? {
        guard let best = records.first(where: { $0.reps == reps }), loadLb > best.loadLb else { return nil }
        return
            "\(reps) reps at \(loadText(loadLb)) would be a new best. Your best for \(reps) is \(loadText(best.loadLb))."
    }
}

nonisolated extension LiftPageFigures {
    /// Builds the figures off the main actor, from the sessions before
    /// `before` when given (a peek mid-workout leaves today out).
    @concurrent
    static func make(
        _ history: ExerciseHistory, exerciseID: String, calibration: Calibration?, before: Date? = nil
    ) async -> LiftPageFigures {
        let earlier = before.map { date in ExerciseHistory(sessions: history.sessions.filter { $0.date < date }) }
        return LiftPageFigures(earlier ?? history, exerciseID: exerciseID, calibration: calibration)
    }
}
