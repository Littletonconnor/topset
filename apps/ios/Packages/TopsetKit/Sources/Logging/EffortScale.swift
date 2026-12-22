import Foundation
import Store
import SwiftUI
import Training

/// How the workout asks how hard a set was. A lifter in their first year
/// counts the reps they had left; everyone else reads RPE. Both are the same
/// answer (RPE 8 is 2 reps left), and the set always stores RPE.
enum EffortScale: Equatable {
    case rpe
    case repsLeft

    init(_ athlete: Athlete?) {
        self = athlete?.experience == .new ? .repsLeft : .rpe
    }

    /// The set card's field: "RPE" or "Reps left".
    var title: String {
        self == .rpe ? String(localized: "RPE") : String(localized: "Reps left")
    }

    /// The button that adds one to a logged set.
    var ask: String {
        self == .rpe ? String(localized: "Add RPE") : String(localized: "Add reps left")
    }

    /// A rating as the field and its key show it: "8", or "2" and "4+".
    func value(_ rpe: Double) -> String {
        guard self == .repsLeft else { return decimalText(rpe) }
        return rpe <= 6 ? "4+" : decimalText(RPE.repsInReserve(rpe))
    }

    /// The line under a key: what the number means.
    func keyLabel(_ rpe: Double) -> String {
        guard self == .repsLeft else { return RPE.reserveLabel(rpe) }
        switch rpe {
        case 9: return String(localized: "rep left")
        case 10: return String(localized: "all out")
        default: return String(localized: "reps left")
        }
    }

    /// A logged set's rating after its figure: "RPE 8" or "2 left".
    func rated(_ rpe: Double) -> String {
        self == .rpe ? "RPE \(decimalText(rpe))" : "\(value(rpe)) left"
    }

    /// The plan's effort: "RPE 7–8" or "2–3 left".
    func range(_ target: Bounds) -> String {
        guard target.min != target.max else { return rated(target.max) }
        guard self == .repsLeft else { return "RPE \(decimalText(target.min))–\(decimalText(target.max))" }
        return "\(value(target.max))–\(value(target.min)) left"
    }

    /// The hardest a set can be and still count: "RPE 8 or easier" or "2 or more left".
    func atMost(_ rpe: Double) -> String {
        guard self == .repsLeft else { return "RPE \(decimalText(rpe)) or easier" }
        let left = RPE.repsInReserve(rpe)
        return left <= 0 ? String(localized: "any effort") : "\(decimalText(left)) or more left"
    }

    /// A progression reason in this scale: "Hit 10, 10 at RPE 9." reads
    /// "Hit 10, 10 with 1 left." for a lifter who counts reps left.
    func reworded(_ reason: String) -> String {
        guard self == .repsLeft else { return reason }
        return RPE.values.reversed().reduce(reason) { text, rpe in
            let number = decimalText(rpe)
            return text.replacingOccurrences(of: " at RPE \(number)", with: " with \(value(rpe)) left")
                .replacingOccurrences(of: "RPE \(number)", with: "\(value(rpe)) left")
        }
    }
}

extension EnvironmentValues {
    /// How this lifter rates a set, set once by the workout.
    @Entry var effortScale: EffortScale = .rpe
}
