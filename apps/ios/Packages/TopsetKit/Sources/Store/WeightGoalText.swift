import Contracts
import Foundation
import Training

/// A weight goal in words: the choices, how the pace is going, and what
/// changed by the end. Today's row and Body both read from here.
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

    /// "Up 0.5 lb a week, right on pace." and "Your goal is 186 lb."
    public static func progress(_ read: WeightTrailRead) -> (lead: String, detail: String) {
        guard let pace = read.pace else {
            return (
                String(localized: "Your goal is \(whole(read.flagLb))."),
                String(localized: "Weigh in a few mornings a week, and your pace shows after three weeks.")
            )
        }
        let goal = String(localized: "Your goal is \(whole(read.flagLb)).")
        let moved = moved(pace)
        if pace.verdict != .on { return (String(localized: "\(moved)."), goal) }
        return read.isOnTrail
            ? (String(localized: "\(moved), right on pace."), goal)
            : (String(localized: "\(moved), a good pace."), goal)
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

    /// "186 lb": a goal 12 weeks off is no place for tenths.
    private static func whole(_ pounds: Double) -> String {
        "\(Int(WeightUnit.current.fromPounds(pounds).rounded())) \(WeightUnit.current.symbol)"
    }

    /// Tenths in the lifter's unit: what they read as no change.
    private static func tenths(_ pounds: Double) -> Int { Int((WeightUnit.current.fromPounds(pounds) * 10).rounded()) }

    private static func weeks(_ count: Int) -> String {
        count == 1 ? String(localized: "1 week") : String(localized: "\(count) weeks")
    }
}
