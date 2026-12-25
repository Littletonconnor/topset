import Observation
import Synchronization

/// How Topset says how hard a set is. A lifter in their first year counts the
/// reps they had left; everyone else reads RPE. Both are the same answer (RPE
/// 8 is 2 reps left), and the set always stores RPE.
public enum EffortScale: Equatable, Sendable {
    case rpe
    case repsLeft

    public init(_ experience: Experience?) {
        self = experience == .new ? .repsLeft : .rpe
    }

    /// The scale every screen shows right now. Views that read it redraw when it changes.
    public static var current: EffortScale { EffortScaleSetting.shared.scale }

    /// The set card's field: "RPE" or "Reps left".
    public var title: String { self == .rpe ? "RPE" : "Reps left" }

    /// The button that adds one to a logged set.
    public var ask: String { self == .rpe ? "Add RPE" : "Add reps left" }

    /// A rating as the field and its key show it: "8", or "2" and "4+".
    public func value(_ rpe: Double) -> String {
        guard self == .repsLeft else { return decimalText(rpe) }
        return rpe <= 6 ? "4+" : decimalText(RPE.repsInReserve(rpe))
    }

    /// The line under a key: what the number means.
    public func keyLabel(_ rpe: Double) -> String {
        guard self == .repsLeft else { return RPE.reserveLabel(rpe) }
        switch rpe {
        case 9: return "rep left"
        case 10: return "all out"
        default: return "reps left"
        }
    }

    /// A rating named with its scale: "RPE 8" or "2 left".
    public func rated(_ rpe: Double) -> String {
        self == .rpe ? "RPE \(decimalText(rpe))" : "\(value(rpe)) left"
    }

    /// The plan's effort: "RPE 7–8" or "2–3 left".
    public func range(_ target: Bounds) -> String {
        guard target.min != target.max else { return rated(target.max) }
        guard self == .repsLeft else { return "RPE \(decimalText(target.min))–\(decimalText(target.max))" }
        return "\(value(target.max))–\(value(target.min)) left"
    }

    /// The effort after a set's figure, joined to it: "315 × 5" takes " @ 8" or ", 2 left".
    public func after(_ rpe: Double) -> String { after(Bounds(min: rpe, max: rpe)) }

    /// "3 × 4–6" takes " @ 7–8" or ", 2–3 left".
    public func after(_ target: Bounds) -> String {
        guard self == .rpe else { return ", \(range(target))" }
        let low = decimalText(target.min)
        return target.min == target.max ? " @ \(low)" : " @ \(low)–\(decimalText(target.max))"
    }

    /// Each set's rating in a row, a dash for one not rated: "RPE 8, –, 9" or "2, –, 1 left".
    public func list(_ ratings: [Double?]) -> String {
        let values = ratings.map { $0.map(value) ?? "–" }.joined(separator: ", ")
        return self == .rpe ? "RPE \(values)" : "\(values) left"
    }

    /// The hardest a set can be and still count: "RPE 8 or easier" or "2 or more left".
    public func atMost(_ rpe: Double) -> String {
        guard self == .repsLeft else { return "RPE \(decimalText(rpe)) or easier" }
        let left = RPE.repsInReserve(rpe)
        return left <= 0 ? "any effort" : "\(decimalText(left)) or more left"
    }

    /// A progression reason in this scale: "Hit 10, 10 at RPE 9." reads "Hit 10, 10 with 1 left."
    /// for a lifter who counts reps left, and "3–6 reps at RPE 8–9" reads "3–6 reps with 1–2 left".
    public func reworded(_ reason: String) -> String {
        guard self == .repsLeft else { return reason }
        return reason.replacing(/(\ at|\ above)?(\ )?RPE\ ([\d.]*\d)(?:–([\d.]*\d))?/) { match in
            let low = (Double(match.output.3) ?? 0).rounded()
            let high = match.output.4.flatMap { Double($0)?.rounded() } ?? low
            let space = match.output.2 ?? ""
            switch match.output.1 {
            case " at": return " with \(range(Bounds(min: low, max: high)))"
            // Harder than RPE 8 is fewer than the 2 left it means.
            case " above": return low < 9 ? " with under \(value(low)) left" : " with 0 left"
            default: return "\(space)\(range(Bounds(min: low, max: high)))"
            }
        }
        .replacing("land your RPE", with: "leave the reps your plan asks for")
    }
}

/// Where the app keeps the lifter's scale for every screen to read, as it does
/// their unit. Observable, so a view that named an effort redraws when it changes.
public final class EffortScaleSetting: Observable, Sendable {
    public static let shared = EffortScaleSetting()

    init() {}

    private let registrar = ObservationRegistrar()
    private let storage = Mutex(EffortScale.rpe)

    public var scale: EffortScale {
        get {
            registrar.access(self, keyPath: \.scale)
            return storage.withLock { $0 }
        }
        set {
            guard newValue != storage.withLock({ $0 }) else { return }
            registrar.withMutation(of: self, keyPath: \.scale) {
                storage.withLock { $0 = newValue }
            }
        }
    }
}
