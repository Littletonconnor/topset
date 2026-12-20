import Foundation
import Store
import Training

/// The share card's words for the workout summary: the biggest new best when
/// there is one, otherwise the workout itself.
extension WorkoutSummaryText {
    /// The moment Share on the summary starts with.
    static func shareMoment(_ result: WorkoutResult) -> ShareMoment {
        if let best = result.bests.max(by: { gain($0) < gain($1) }) { return shareMoment(best) }
        return workoutMoment(result)
    }

    /// "245 × 6 @ 8" and "Est. max 300 lb, up 15 lb"; without weights "+5%" and "Est. max, up 5%".
    static func shareMoment(_ best: WorkoutResult.Best) -> ShareMoment {
        let max = "Est. max \(loadLabel(best.best.e1rmLb, whole: true))"
        let percent = percentUp(best)
        let up = best.previousLb.map { best.best.e1rmLb - $0 }.flatMap {
            $0 > 0 && loadText($0, whole: true) != "0" ? $0 : nil
        }
        return ShareMoment(
            kind: .best, kicker: String(localized: "New best"), title: best.name, exerciseID: best.exerciseID,
            headline: best.best.fromSet,
            headlineWithoutWeights: percent.map { "+\($0)%" } ?? String(localized: "New best"),
            detail: up.map { "\(max), up \(loadLabel($0, whole: true))" } ?? max,
            detailWithoutWeights: percent.map { String(localized: "Est. max, up \($0)%") }
                ?? String(localized: "Est. max"))
    }

    /// "48 min" and "6 lifts · 18 sets · 2 new bests"; no loads in either.
    static func workoutMoment(_ result: WorkoutResult) -> ShareMoment {
        let minutes = max(1, Int((Double(result.figures.durationSeconds) / 60).rounded()))
        let lifts = result.nextTimes.count == 1 ? "1 lift" : "\(result.nextTimes.count) lifts"
        let sets = result.figures.workingSets == 1 ? "1 set" : "\(result.figures.workingSets) sets"
        let bests: String? =
            switch result.bests.count {
            case 0: nil
            case 1: "1 new best"
            default: "\(result.bests.count) new bests"
            }
        let detail = [lifts, sets, bests].compactMap { $0 }.joined(separator: " · ")
        return ShareMoment(
            kind: .workout, kicker: result.startedAt.formatted(.dateTime.weekday(.wide)), title: result.name,
            exerciseID: result.nextTimes.first?.exerciseID, headline: "\(minutes) min",
            headlineWithoutWeights: "\(minutes) min",
            detail: detail, detailWithoutWeights: detail)
    }

    private static func gain(_ best: WorkoutResult.Best) -> Double {
        best.previousLb.map { (best.best.e1rmLb - $0) / max($0, 1) } ?? 0
    }

    /// Whole percent up on the last best, nil below 1%.
    private static func percentUp(_ best: WorkoutResult.Best) -> Int? {
        guard let previous = best.previousLb, previous > 0 else { return nil }
        let percent = Int(((best.best.e1rmLb - previous) / previous * 100).rounded())
        return percent >= 1 ? percent : nil
    }
}
