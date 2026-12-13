import Foundation
import Training

/// The chips under the keypad's fields: real numbers the lifter is likely to
/// type, one tap each.
extension SetEntrySheet {
    struct Shortcut: Hashable {
        let value: Double
        /// "plan", "last time", "set 1", or nil for a bare number.
        let note: String?
    }

    /// Weight: the planned weight, this set last time, and the set before,
    /// each once. With none of them, round starting weights for the kind of
    /// lift, so a first set is still one tap.
    static func weightShortcuts(
        planned: Double?, lastTime: Double?, previous: (label: String, loadLb: Double?)?, loading: LoadingType?
    ) -> [Shortcut] {
        var seen = Set<Double>()
        var out: [Shortcut] = []
        func add(_ value: Double?, _ note: String) {
            guard let value, value > 0, seen.insert(value).inserted else { return }
            out.append(Shortcut(value: value, note: note))
        }
        add(planned, String(localized: "plan"))
        add(lastTime, String(localized: "last time"))
        if let previous { add(previous.loadLb, String(localized: "set \(previous.label)")) }
        guard out.isEmpty else { return out }
        return startingWeights(loading).map { Shortcut(value: $0, note: nil) }
    }

    /// Reps: every count in the target range, at most five.
    static func repShortcuts(range: Bounds?) -> [Shortcut] {
        guard let range else { return [] }
        let low = Int(range.min)
        let high = Int(range.max)
        guard low > 0, high >= low, high - low < 5 else { return [] }
        return (low...high).map { reps in
            Shortcut(value: Double(reps), note: reps == high && high > low ? String(localized: "top") : nil)
        }
    }

    /// Round first weights: the bar and common plate pairs for a barbell,
    /// pairs of dumbbells, round machine and cable stacks.
    static func startingWeights(_ loading: LoadingType?, unit: WeightUnit = .current) -> [Double] {
        let pounds = unit == .pounds
        let values: [Double] =
            switch loading {
            case .barbell: pounds ? [45, 95, 135, 185] : [20, 40, 60, 80]
            case .dumbbell: pounds ? [15, 25, 35, 45] : [6, 10, 14, 20]
            case .machine, .cable: pounds ? [50, 70, 90, 110] : [20, 30, 40, 50]
            case .bodyweight, .time, nil: []
            }
        return values.map { unit.toPounds($0) }
    }
}
