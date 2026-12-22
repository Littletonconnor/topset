import Foundation
import Store
import Training

/// The share cards the workout summary offers: the workout itself, and the
/// biggest new best when there is one.
extension WorkoutSummaryText {
    /// What Share on the summary offers: the whole workout, then its biggest new best.
    static func shareMoments(_ result: WorkoutResult, workout: ShareMoment) -> [ShareMoment] {
        let best = result.bests.max { gain($0) < gain($1) }
        return [workout] + (best.map { [shareMoment($0)] } ?? [])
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
