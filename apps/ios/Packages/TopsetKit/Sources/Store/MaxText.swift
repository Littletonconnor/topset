import Contracts
import Foundation
import Training

/// What Topset says about a lifter's maxes.
public enum MaxText {
    /// "85% of 315".
    public static func percent(_ pct: Double, of maxLb: Double) -> String {
        String(localized: "\(decimalText(pct))% of \(loadText(maxLb))")
    }

    /// "Your max: 315", beside a set whose weight came from it.
    public static func yours(_ maxLb: Double) -> String {
        String(localized: "Your max: \(loadText(maxLb))")
    }

    /// "85% of 315.", and what to do on the last set of the heaviest week.
    static func because(_ pct: Double, of maxLb: Double, pastReps: Bool) -> String {
        let percent = String(localized: "\(percent(pct, of: maxLb)).")
        guard pastReps else { return percent }
        return String(localized: "\(percent) On the last set, do more reps if you can and stop with 1 left.")
    }

    /// "Back Squat max 315 → 325 lb", for the change log.
    static func moved(_ exerciseID: String, from: Double?, to: Double) -> String {
        let name = Catalog.name(exerciseID)
        return from.map { String(localized: "\(name) max \(loadText($0)) → \(loadLabel(to))") }
            ?? String(localized: "\(name) max \(loadLabel(to))")
    }

    /// Why a percent lift's first workout has no weight of its own.
    public static var firstWorkout: String {
        String(localized: "Work up to a hard set of 5. It sets the max your weights come from.")
    }

    /// "265 lb with your max of 315."
    public static func note(loadLb: Double, maxLb: Double) -> String {
        String(localized: "\(loadLabel(loadLb)) with your max of \(loadText(maxLb)).")
    }

    /// "Your squat max is up to 325".
    public static func title(_ steps: MaxSteps) -> String {
        guard let lead = steps.lead else { return "" }
        let (name, max) = (short(lead.id), loadText(lead.step.to))
        return lead.step.to > lead.step.from
            ? String(localized: "Your \(name) max is up to \(max)")
            : String(localized: "Your \(name) max comes down to \(max)")
    }

    /// "You did 265 × 5 when the program asked for 3."
    public static func lead(_ steps: MaxSteps) -> String {
        guard let step = steps.lead?.step else { return "" }
        if step.to < step.from {
            return String(localized: "You came up short twice in a row. A little lighter gets you moving again.")
        }
        guard let pastPlan = step.pastPlan else { return String(localized: "You got every rep the program asked for.") }
        return String(
            localized:
                "You did \(loadText(pastPlan.loadLb)) × \(pastPlan.reps) when the program asked for \(pastPlan.planned)."
        )
    }

    /// "3 lifts go up", for the card on the week's page.
    public static func detail(_ steps: MaxSteps) -> String {
        let up = steps.lifts.count { $0.step.to > $0.step.from }
        guard up > 0 else { return String(localized: "New weights for the next \(steps.weeks) weeks") }
        return up == 1 ? String(localized: "1 lift goes up") : String(localized: "\(up) lifts go up")
    }

    /// Why a lift doesn't go up: "Missed a rep in week 3". Nil when it does.
    public static func reason(_ step: MaxStep) -> String? {
        switch step.reason {
        case .made: nil
        case .missed(let week): String(localized: "Missed a rep in week \(week)")
        case .stuck: String(localized: "Missed twice, so it starts lighter")
        case .notDone: String(localized: "Heaviest week not trained")
        }
    }

    /// "Use these for the next 4 weeks".
    public static func button(_ steps: MaxSteps) -> String {
        steps.weeks == 1
            ? String(localized: "Use these next week")
            : String(localized: "Use these for the next \(steps.weeks) weeks")
    }

    /// "squat" for Back Squat: how a lifter says it.
    static func short(_ exerciseID: String) -> String {
        switch exerciseID {
        case "back-squat": String(localized: "squat")
        case "barbell-bench-press": String(localized: "bench")
        case "deadlift": String(localized: "deadlift")
        default: Catalog.name(exerciseID).lowercased()
        }
    }
}
