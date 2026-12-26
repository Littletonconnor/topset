import Foundation
import Store
import Training

/// The first workout after two weeks away: what the lifter still has.
extension WorkoutSummaryText {
    struct Back: Equatable {
        struct Lift: Equatable, Identifiable {
            let id: String
            /// "Leg Press 165 × 11".
            let title: String
            /// "5 lb lighter than before the break, same reps".
            let detail: String
        }

        /// "After 6 weeks away".
        let eyebrow: String
        /// The first lift done, for the picture.
        let exerciseID: String
        let lifts: [Lift]
    }

    /// Nil on any other day.
    static func back(_ result: WorkoutResult) -> Back? {
        guard let days = result.daysAway, let first = result.nextTimes.first(where: trained) else { return nil }
        let kept = result.nextTimes.compactMap { next -> KeptAfterBreak? in
            guard next.measure == nil else { return nil }
            return KeptAfterBreak(
                exerciseID: next.exerciseID, name: next.name, today: next.sets, last: next.lastTime,
                assisted: next.columns?.columns.contains(.load(.assist)) ?? false)
        }
        return Back(
            eyebrow: String(localized: "After \(days / 7) weeks away"), exerciseID: first.exerciseID,
            lifts: KeptAfterBreak.best(kept).map {
                Back.Lift(id: $0.exerciseID, title: title($0), detail: detail($0))
            })
    }

    private static func title(_ kept: KeptAfterBreak) -> String {
        let reps = kept.top.reps ?? 0
        guard let load = kept.top.loadLb, load > 0 else {
            return "\(kept.name) \(reps == 1 ? "1 rep" : "\(reps) reps")"
        }
        return "\(kept.name) \(loadText(load)) × \(reps)"
    }

    static func detail(_ kept: KeptAfterBreak) -> String {
        let reps = abs(kept.repsChange) == 1 ? String(localized: "1 rep") : "\(abs(kept.repsChange)) reps"
        guard kept.loadChange != 0 else {
            if kept.repsChange == 0 { return String(localized: "The same as before the break") }
            return kept.repsChange > 0
                ? String(localized: "\(reps) more than before the break")
                : String(localized: "\(reps) fewer than before the break")
        }
        let load = loadLabel(abs(kept.loadChange))
        guard kept.loadChange < 0 else { return String(localized: "\(load) more than before the break") }
        let lighter = String(localized: "\(load) lighter than before the break")
        if kept.repsChange == 0 { return lighter + String(localized: ", same reps") }
        return lighter
            + (kept.repsChange > 0 ? String(localized: ", \(reps) more") : String(localized: ", \(reps) fewer"))
    }
}
