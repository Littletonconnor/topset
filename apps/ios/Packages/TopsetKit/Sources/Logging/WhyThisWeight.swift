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
        /// The first sets go heavier than the rest.
        var oneSetAtATime = false
        /// A lighter session: a planned deload week, or a day made lighter.
        var deload = false
        /// First time back after more than 4 weeks away.
        var back = false
        var onBlocks = false
        /// A new lifter's barbell compound, which adds weight before reps.
        var linear = false
        /// Reps left in a lifter's first year, RPE after.
        var effort = EffortScale.rpe
        /// The weight on the next working set.
        var todayLb: Double?
        /// The weight the workout opened with.
        var plannedLb: Double?
        /// The heaviest of last time's working sets, and the reps they got.
        var lastLb: Double?
        var lastReps: [Int] = []
        var plannedSets = 0
        /// The next weight up this gym can load.
        var nextLb: Double?
        /// The weight the lift's own history gives, which a lighter day sits under.
        var earnedLb: Double?
        /// More weight is more work: not so for assisted lifts, holds and lifts done in reps alone.
        var climbs = false
        /// The weight goes up on reps, by Topset's rule: not a fixed weight, or one the lifter's AI sets.
        var movesByReps = true
        /// The weight is on top of the lifter's own.
        var addsWeight = false
        /// Each set has a weight and reps of its own.
        var setBySet = false
        /// A top set with lighter sets after it.
        var topSetOnly = false
        /// Set for a weight that is a percent of a max.
        var percent: Percent?
    }

    /// Nil when there's nothing to say, and then the menu has no Why this weight.
    static func parts(_ facts: Facts) -> [Part]? {
        var parts: [Part] = []
        if let state = facts.learning, let part = learning(state, facts) { parts.append(part) }
        if let reason = facts.reason.map(facts.effort.reworded), let part = rule(reason, facts) { parts.append(part) }
        if facts.onBlocks { parts.append(onBlocksPart) }
        return parts.isEmpty ? nil : parts
    }

    static let targetTitle = String(localized: "Today's target")

    static let onBlocksPart = Part(
        title: String(localized: "Set up on blocks"),
        detail: String(
            localized:
                "Plates smaller than full size leave the bar low. Raise it on blocks or stacked plates so it starts at mid-shin."
        ))

    /// The rule behind the reason, when Topset knows which one set it.
    private static func rule(_ reason: String, _ facts: Facts) -> Part? {
        if facts.deload || facts.decision == .deload {
            return Part(
                title: String(localized: "Lighter today"), reason: reason,
                detail: String(
                    localized:
                        "A lighter workout lets fatigue clear. Next time picks up at the weight your last full workout earned."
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
            return Part(title: targetTitle, reason: reason)
        }
        if facts.oneSetAtATime {
            return Part(
                title: String(localized: "One set at a time"), reason: reason,
                detail: String(
                    localized:
                        "The next weight is a big jump for this lift, so the first sets take it and the rest keep their reps. Each set follows as you get stronger."
                ))
        }
        switch decision {
        case .addLoad:
            return Part(title: String(localized: "Moving up"), reason: reason, detail: movingUp(facts))
        case .addReps:
            return Part(
                title: String(localized: "Adding reps"), reason: reason,
                detail: String(
                    localized: "Same weight until every set reaches the top of the rep range. Then the weight goes up.")
            )
        case .addTime, .addDistance:
            return Part(
                title: String(localized: "Going further"), reason: reason,
                detail: String(localized: "Every set reached the target, so the next one asks a step more."))
        case .hold:
            return Part(title: String(localized: "Same weight"), reason: reason, detail: holding(facts))
        case .drop:
            return Part(
                title: String(localized: "Going lighter"), reason: reason,
                detail: String(
                    localized:
                        "A lighter weight puts every rep back in reach, then the weight climbs again."
                ))
        case .deload:
            return nil
        case .firstTime:
            // With no load yet, Finding its weight already says how to pick one.
            if facts.learning == .finding, !facts.hasLoad { return nil }
            return Part(
                title: String(localized: "First time"), reason: reason,
                detail: String(localized: "Next workout's target comes from what you log and rate today."))
        }
    }
}

/// The two rules a new lifter's barbell lifts word their own way.
extension WhyThisWeight {
    private static func movingUp(_ facts: Facts) -> String {
        facts.linear
            ? String(
                localized:
                    "Every set hit its reps at the planned effort, so the weight goes up. Newer lifters add weight before reps."
            )
            : String(
                localized:
                    "Every set reached the top of the rep range, so the lift steps up and the reps start again from the bottom."
            )
    }

    private static func holding(_ facts: Facts) -> String {
        facts.linear
            ? String(
                localized: "Hit your reps on every set and the weight goes up. Miss repeatedly and it comes down."
            )
            : String(
                localized:
                    "Hit the top of the range on every set and the weight goes up. Miss repeatedly and it comes down."
            )
    }
}
