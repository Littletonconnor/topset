import Foundation
import Training

/// Why this weight while Topset is still learning the lift.
extension WhyThisWeight {
    /// Finding its weight or Settling in, and what the lifter does about it.
    static func learning(_ state: CalibrationState, _ facts: Facts) -> Part? {
        let rated =
            facts.effort == .rpe
            ? String(
                localized:
                    "Rate each working set. One that's too hard makes the next lighter, and one that's far too easy makes it heavier."
            )
            : String(
                localized:
                    "Say how many reps you had left on each working set. Too few makes the next lighter, and far too many makes it heavier."
            )
        switch state {
        case .finding:
            guard facts.hasLoad else {
                return Part(title: String(localized: "Finding its weight"), detail: firstPick(facts))
            }
            return Part(title: String(localized: "Finding its weight"), detail: "\(guessSource(facts)) \(rated)")
        case .settling:
            return Part(
                title: String(localized: "Settling in"),
                detail: facts.effort == .rpe
                    ? String(
                        localized:
                            "One or two more sets near your target RPE lock this in. Until then, one that's far too easy makes the next heavier."
                    )
                    : String(
                        localized:
                            "One or two more sets near your target reps left lock this in. Until then, one that's far too easy makes the next heavier."
                    ))
        case .calibrated:
            return nil
        }
    }

    /// "A first guess from your Back Squat", over the picture of it.
    static func guessTitle(_ facts: Facts) -> String {
        let sentence = guessSource(facts)
        return sentence.hasSuffix(".") ? String(sentence.dropLast()) : sentence
    }

    /// What rating a set does to the next one, in the lifter's own scale.
    static func rateEachSet(_ effort: EffortScale) -> String {
        effort == .rpe
            ? String(
                localized:
                    "Rate each set. One that's too easy makes the next heavier, and one that's too hard makes it lighter."
            )
            : String(
                localized:
                    "Say how many reps you had left on each set. Too many makes the next heavier, and too few makes it lighter."
            )
    }

    /// No load yet: the first working set is the lifter's pick, aimed at the
    /// top of the range with the planned reps left.
    static func firstPick(_ facts: Facts) -> String {
        let reps = decimalText(facts.reps?.max ?? 8)
        let rpe = facts.rpe?.max ?? 8
        let left = decimalText(RPE.isValid(rpe) ? RPE.repsInReserve(rpe) : 2)
        guard facts.effort == .rpe else {
            return String(
                localized:
                    "Warm up, then pick a weight you could lift for \(reps) reps with \(left) left. Say how many you had left and Topset sets the rest from it."
            )
        }
        return String(
            localized:
                "Warm up, then pick a weight you could lift for \(reps) reps with \(left) left (RPE \(decimalText(rpe))). Rate that set and Topset sets the rest from it."
        )
    }

    /// Where the first guess came from.
    private static func guessSource(_ facts: Facts) -> String {
        switch facts.source ?? .floor {
        case .related:
            if let name = facts.fromName { return String(localized: "A first guess from your \(name).") }
            return String(localized: "A first guess from a related lift you've logged.")
        case .bodyweight:
            return String(localized: "A first guess from your body weight and experience.")
        case .history:
            return String(localized: "Your logged sets give a first read.")
        case .floor:
            return String(localized: "A light weight to start from.")
        }
    }
}
