import Foundation
import Training

extension BlockRecap.Row {
    /// What went up from its first best set to its best since, and that first set: "15 lb" from "225 × 5".
    var gain: (up: String, from: String) {
        guard let fromLoad = from.loadLb, let toLoad = to.loadLb, fromLoad > 0 || toLoad > 0 else {
            let more = (to.reps ?? 0) - (from.reps ?? 0)
            return (Self.reps(more), Self.reps(from.reps ?? 0))
        }
        let start = "\(loadText(fromLoad)) × \(from.reps ?? 0)"
        if toLoad > fromLoad { return (loadLabel(toLoad - fromLoad), start) }
        return (Self.reps(max((to.reps ?? 0) - (from.reps ?? 0), 0)), start)
    }

    /// The best set since: "240 × 5", or "11 reps" on a lift without weight.
    var best: String {
        guard let load = to.loadLb, load > 0 else { return Self.reps(to.reps ?? 0) }
        return "\(loadText(load)) × \(to.reps ?? 0)"
    }

    private static func reps(_ count: Int) -> String {
        count == 1 ? String(localized: "1 rep") : String(localized: "\(count) reps")
    }
}
