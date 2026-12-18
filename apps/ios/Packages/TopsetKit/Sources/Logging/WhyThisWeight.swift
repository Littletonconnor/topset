import Foundation
import Training

/// What Why this weight says: one titled part for each thing behind today's
/// load, in order. Where Topset is in learning the lift, then the rule that
/// set the load with its own line ("Hit 10, 10, 10. Adding 5 lb."), then how
/// to set up a floor pull lighter than plate height. Each part's detail says
/// what the state means and what the lifter does with it, as a coach would.
enum WhyThisWeight {
    struct Part: Hashable {
        let title: String
        /// The rule's own line for today, quoted as it was given.
        var reason: String?
        /// What the state means and what to do with it.
        var detail: String?
    }

    /// Everything Why this weight reads, gathered when the workout opens so
    /// the sheet opens on a tap without a fetch.
    struct Facts {
        /// How far along Topset is with the lift; nil once it knows it.
        var learning: CalibrationState?
        /// Where the first guess came from.
        var source: CalibrationSource?
        /// The name of the lift a first guess came from.
        var fromName: String?
        /// Whether today's working sets have a load yet.
        var hasLoad: Bool
        var reps: Bounds?
        var rpe: Bounds?
        /// The target's reason on the lift.
        var reason: String?
        /// What progression last decided, when its line is today's reason.
        var decision: NextTargetResult.Decision?
        /// A lighter session: a planned deload week, or a day made lighter.
        var deload = false
        /// First time back after more than 4 weeks away.
        var back = false
        var onBlocks = false
    }

    /// Nil when there's nothing to say, and then the menu has no Why this weight.
    static func parts(_ facts: Facts) -> [Part]? {
        var parts: [Part] = []
        if let state = facts.learning, let part = learning(state, facts) { parts.append(part) }
        if let reason = facts.reason, let part = rule(reason, facts) { parts.append(part) }
        if facts.onBlocks {
            parts.append(
                Part(
                    title: String(localized: "Set up on blocks"),
                    detail: String(
                        localized:
                            "Plates smaller than full size leave the bar low. Raise it on blocks or stacked plates so it starts at mid-shin."
                    )))
        }
        return parts.isEmpty ? nil : parts
    }

    /// Finding its weight or Settling in, and what the lifter does about it.
    private static func learning(_ state: CalibrationState, _ facts: Facts) -> Part? {
        let rated = String(localized: "Rate each working set: 2 or more RPE off target moves the next set 4% a point.")
        switch state {
        case .finding:
            guard facts.hasLoad else {
                return Part(title: String(localized: "Finding its weight"), detail: firstPick(facts))
            }
            return Part(title: String(localized: "Finding its weight"), detail: "\(guessSource(facts)) \(rated)")
        case .settling:
            return Part(
                title: String(localized: "Settling in"),
                detail: String(
                    localized:
                        "One or two more sets near your target RPE lock this in. Until then, a set 2 or more RPE off moves the next one."
                ))
        case .calibrated:
            return nil
        }
    }

    /// No load yet: the first working set is the lifter's pick, aimed at the
    /// top of the range with the planned reps left.
    static func firstPick(_ facts: Facts) -> String {
        let reps = decimalText(facts.reps?.max ?? 8)
        let rpe = facts.rpe?.max ?? 8
        let left = decimalText(RPE.isValid(rpe) ? RPE.repsInReserve(rpe) : 2)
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
            return String(localized: "A starting weight from your program.")
        }
    }

    /// The rule behind the reason, when Topset knows which one set it.
    private static func rule(_ reason: String, _ facts: Facts) -> Part? {
        if facts.deload || facts.decision == .deload {
            return Part(
                title: String(localized: "Lighter today"), reason: reason,
                detail: String(
                    localized:
                        "A lighter session lets fatigue clear. Progression skips it, and next time goes back to the load lifted before it."
                ))
        }
        guard let decision = facts.decision else {
            if facts.back {
                return Part(
                    title: String(localized: "Back after a break"), reason: reason,
                    detail: String(
                        localized:
                            "Strength holds for 4 weeks off, then fades about 1% a week. A lighter first day finds your level, and the load climbs back fast."
                    ))
            }
            return Part(title: String(localized: "Today's target"), reason: reason)
        }
        switch decision {
        case .addLoad:
            return Part(
                title: String(localized: "Moving up"), reason: reason,
                detail: String(
                    localized:
                        "Every set reached the top of the rep range, so the lift steps up and the reps start again from the bottom."
                ))
        case .addReps:
            return Part(
                title: String(localized: "Adding reps"), reason: reason,
                detail: String(
                    localized: "Same weight until every set reaches the top of the rep range. Then the load goes up."))
        case .addTime, .addDistance:
            return Part(
                title: String(localized: "Going further"), reason: reason,
                detail: String(localized: "Every set reached the target, so the next one asks a step more."))
        case .hold:
            return Part(
                title: String(localized: "Same weight"), reason: reason,
                detail: String(
                    localized:
                        "A load moves on clear evidence: the top of the range on every set to go up, repeated misses to go down."
                ))
        case .drop:
            return Part(
                title: String(localized: "Going lighter"), reason: reason,
                detail: String(
                    localized:
                        "Recent sessions landed under the range or harder than planned. A lighter load puts every set back in range, then the weight climbs again."
                ))
        case .deload:
            return nil
        case .firstTime:
            // With no load yet, Finding its weight already says how to pick one.
            if facts.learning == .finding, !facts.hasLoad { return nil }
            return Part(
                title: String(localized: "First time"), reason: reason,
                detail: String(localized: "Next session's target comes from what you log and rate today."))
        }
    }
}
