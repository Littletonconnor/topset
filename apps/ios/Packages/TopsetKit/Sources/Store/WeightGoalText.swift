import Contracts
import Foundation
import Training

/// A weight goal in words: the choices, how the pace is going, and what to
/// eat when it is off. Today's row, Body and the fix all read from here.
public enum WeightGoalText {
    public static func title(_ way: BodyDirection) -> String {
        switch way {
        case .gain: String(localized: "Gain slowly")
        case .hold: String(localized: "Hold steady")
        case .lose: String(localized: "Lose fat")
        }
    }

    /// "About 0.5 lb a week. The best way to build muscle."
    public static func detail(_ way: BodyDirection, _ target: BodyTarget) -> String {
        switch way {
        case .gain: String(localized: "About \(size(target.aim)) a week. The best way to build muscle.")
        case .hold: String(localized: "Stay where you are. Muscle still grows, more slowly.")
        case .lose: String(localized: "About \(size(target.aim)) a week, so you keep your muscle.")
        }
    }

    /// "Gain 0.5 lb a week".
    public static func button(_ way: BodyDirection, _ target: BodyTarget) -> String {
        switch way {
        case .gain: String(localized: "Gain \(size(target.aim)) a week")
        case .hold: String(localized: "Hold my weight")
        case .lose: String(localized: "Lose \(size(target.aim)) a week")
        }
    }

    /// "Up 0.5 lb a week, right on the trail." and "The flag is 186 lb."
    public static func progress(_ read: WeightTrailRead) -> (lead: String, detail: String) {
        guard let pace = read.pace else {
            return (
                String(localized: "The flag is \(whole(read.flagLb))."),
                String(localized: "Weigh in a few mornings a week, and your pace shows after three weeks.")
            )
        }
        let flag = String(localized: "The flag is \(whole(read.flagLb)).")
        let moved = moved(pace)
        if pace.verdict != .on { return (String(localized: "\(moved)."), flag) }
        return read.isOnTrail
            ? (String(localized: "\(moved), right on the trail."), flag)
            : (String(localized: "\(moved), a good pace."), flag)
    }

    /// "You’re gaining too fast".
    public static func off(_ read: WeightTrailRead) -> String {
        let isAbove = read.pace?.verdict == .above
        let change = read.pace?.lbWeek ?? 0
        switch read.goal.direction {
        case .gain:
            if isAbove { return String(localized: "You’re gaining too fast") }
            return change < 0 ? String(localized: "You’re losing weight") : String(localized: "You’re not gaining yet")
        case .hold:
            return isAbove ? String(localized: "Your weight is going up") : String(localized: "Your weight is dropping")
        case .lose:
            if !isAbove { return String(localized: "You’re losing too fast") }
            return change < 0 ? String(localized: "You’re losing slowly") : String(localized: "You’re not losing yet")
        }
    }

    /// "Up 1.4 lb a week for 3 weeks".
    public static func proof(_ read: WeightTrailRead) -> String {
        guard let pace = read.pace else { return "" }
        guard tenths(pace.lbWeek) != 0 else { return String(localized: "The same for \(weeks(read.paceWeeks))") }
        return String(localized: "\(moved(pace)) for \(weeks(read.paceWeeks))")
    }

    /// The proof and why it matters.
    public static func lead(_ read: WeightTrailRead) -> String {
        let isAbove = read.pace?.verdict == .above
        let why =
            switch read.goal.direction {
            case .gain:
                isAbove
                    ? String(localized: "Muscle can’t grow that quickly, so the extra is mostly fat.")
                    : String(localized: "Your training is asking for muscle, and it needs food to build it.")
            case .hold:
                isAbove
                    ? String(localized: "A little less food holds it where you want it.")
                    : String(localized: "A little more food holds it where you want it.")
            case .lose:
                isAbove
                    ? String(localized: "A small change to what you eat gets it moving.")
                    : String(localized: "That quickly, some of what you lose is muscle.")
            }
        return "\(proof(read)). \(why)"
    }

    /// "Eat about 450 calories less a day" and "It brings you back to 0.5 lb a week".
    public static func fix(_ read: WeightTrailRead) -> (title: String, detail: String) {
        let calories = Int(read.pace?.caloriesDay ?? 0)
        let title =
            calories < 0
            ? String(localized: "Eat about \(-calories) calories less a day")
            : String(localized: "Eat about \(calories) calories more a day")
        let aim = size(read.goal.target.aim)
        let detail =
            switch read.goal.direction {
            case .gain: String(localized: "Aim to gain \(aim) a week")
            case .hold: String(localized: "Aim to stay where you started")
            case .lose: String(localized: "Aim to lose \(aim) a week")
            }
        return (title, detail)
    }

    /// Once the twelve weeks are over: "Up 5.5 lb in 12 weeks".
    public static func done(_ read: WeightTrailRead) -> (title: String, detail: String) {
        let change = (read.weeks.last?.averageLb ?? read.goal.startLb) - read.goal.startLb
        let title =
            tenths(change) == 0
            ? String(localized: "You held your weight")
            : change > 0
                ? String(localized: "You gained \(size(change))") : String(localized: "You lost \(size(change))")
        return (title, String(localized: "\(weeks(WeightGoal.weeks)) done. Pick what’s next"))
    }

    /// "Up 0.5 lb a week", "Holding steady".
    private static func moved(_ pace: BodyPace) -> String {
        guard tenths(pace.lbWeek) != 0 else { return String(localized: "Holding steady") }
        return pace.lbWeek > 0
            ? String(localized: "Up \(size(pace.lbWeek)) a week")
            : String(localized: "Down \(size(pace.lbWeek)) a week")
    }

    private static func size(_ pounds: Double) -> String { BodyText.text(.bodyweightLb, abs(pounds)) }

    /// "186 lb": a flag 12 weeks off is no place for tenths.
    private static func whole(_ pounds: Double) -> String {
        "\(Int(WeightUnit.current.fromPounds(pounds).rounded())) \(WeightUnit.current.symbol)"
    }

    /// Tenths in the lifter's unit: what they read as no change.
    private static func tenths(_ pounds: Double) -> Int { Int((WeightUnit.current.fromPounds(pounds) * 10).rounded()) }

    private static func weeks(_ count: Int) -> String {
        count == 1 ? String(localized: "1 week") : String(localized: "\(count) weeks")
    }
}
