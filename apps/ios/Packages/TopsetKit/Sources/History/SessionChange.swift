import Foundation
import Store
import Training

/// What moved in a lift since the session before: "+5 lb", "+1 rep",
/// "Same", "−5 lb", or "First". Only a gain is green; a lighter day reads
/// in grey, never red.
nonisolated enum SessionChange: Hashable, Sendable {
    case up(String)
    case same
    case down(String)
    case first

    /// The measure for a hold's, carry's or cardio's history; nil for a lift in reps.
    static func measure(_ history: ExerciseHistory, tracking: Tracking) -> Measure? {
        history.best.map { Measure(best: $0, tracking: tracking, scale: history.scale) }
    }

    var text: String {
        switch self {
        case .up(let text), .down(let text): text
        case .same: String(localized: "Same")
        case .first: String(localized: "First")
        }
    }

    /// Whether a day that set the lift's best estimate shows a PR. A lift's
    /// first session is its best by default, so it reads First alone.
    func marksRecord(_ isBest: Bool) -> Bool {
        isBest && self != .first
    }

    var isUp: Bool {
        if case .up = self { true } else { false }
    }

    /// How a hold, carry or piece of cardio is compared: its own best.
    nonisolated struct Measure: Hashable, Sendable {
        let best: MeasureBest
        let tracking: Tracking
        let scale: DistanceUnit
    }

    /// Compares the top sets: the heaviest working set, then its reps. Lifts
    /// with no load compare their most reps; holds, carries and cardio their
    /// own best (`measure`).
    static func between(_ now: [SetInput], _ before: [SetInput]?, measure: Measure? = nil) -> SessionChange {
        guard let before else { return .first }
        if let measure {
            let best = measure.best
            guard let value = best.value(of: now, tracking: measure.tracking),
                let last = best.value(of: before, tracking: measure.tracking),
                let text = best.changeText(value - last, scale: measure.scale)
            else { return .same }
            return value > last ? .up(text) : .down(text)
        }
        if let top = DaySummary.top(now), let last = DaySummary.top(before), let load = top.loadLb,
            let lastLoad = last.loadLb
        {
            let shown = WeightUnit.current
            let change = shown.fromPounds(load) - shown.fromPounds(lastLoad)
            if abs(change) >= 0.01 {
                let size = "\(decimalText(abs(change))) \(shown.symbol)"
                return change > 0 ? .up("+\(size)") : .down("−\(size)")
            }
            return reps((top.reps ?? 0) - (last.reps ?? 0))
        }
        let most = { (sets: [SetInput]) in sets.filter { $0.type != .warmup }.compactMap(\.reps).max() ?? 0 }
        return reps(most(now) - most(before))
    }

    private static func reps(_ change: Int) -> SessionChange {
        guard change != 0 else { return .same }
        let size = abs(change) == 1 ? "1 rep" : "\(abs(change)) reps"
        return change > 0 ? .up("+\(size)") : .down("−\(size)")
    }
}
