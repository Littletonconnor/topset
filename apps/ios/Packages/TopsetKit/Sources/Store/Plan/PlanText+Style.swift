import Contracts
import Foundation
import Training

/// How a set style reads: its name in a picker, what it asks of the lifter,
/// and its part of a prescription line, "rest-pause ×2".
extension PlanText {
    /// "Rest-pause": a style's name, as Sets… and the Style pickers show it.
    public static func styleName(_ scheme: Prescription.Scheme) -> String {
        switch scheme {
        case .straight: String(localized: "Straight sets")
        case .topBackoff: String(localized: "Top set + back-offs")
        case .restPause: String(localized: "Rest-pause")
        case .myoReps: String(localized: "Myo-reps")
        case .drop: String(localized: "Drop set")
        }
    }

    /// How a style is done, in a coach's words.
    public static func styleHow(_ scheme: Prescription.Scheme) -> String {
        switch scheme {
        case .straight:
            String(localized: "Every set at the same weight, with full rest between.")
        case .topBackoff:
            String(localized: "One heavy set, then back-offs set from how it went. The top set moves your weights.")
        case .restPause:
            String(localized: "Near failure, pause, then minis at the same weight. The first set moves your weights.")
        case .myoReps:
            String(localized: "A set of 15–20, then minis of 3–5 after short pauses, until one falls under 3.")
        case .drop:
            String(localized: "Near failure, then strip the weight and go again. The first set moves your weights.")
        }
    }

    /// "rest-pause ×2", "myo-reps", "drop set ×2"; nil for straight sets and back-offs.
    public static func style(_ prescription: Prescription) -> String? {
        let input = SetStyle.Input(
            scheme: prescription.scheme.rawValue, miniSets: prescription.miniSets, pauseS: prescription.pauseSeconds,
            dropPct: prescription.dropPct)
        return SetStyle(input)?.text
    }
}
