import Contracts
import Foundation
import Store
import Training

/// How a week went in words, in the lifter's unit: each goal's status, and
/// the one suggestion's title, reason and button.
enum CheckInText {
    /// "260 × 5" in the lifter's unit.
    static func set(_ set: GoalSet) -> String {
        HouseText.set(loadLb: set.loadLb, reps: set.reps, rpe: nil)
    }

    /// "On pace", "Ahead", "Behind", "Stuck", "Hit".
    static func status(_ status: GoalStatus) -> String {
        switch status {
        case .reached: String(localized: "Hit")
        case .ahead: String(localized: "Ahead")
        case .onPace: String(localized: "On pace")
        case .behind: String(localized: "Behind")
        case .flat: String(localized: "Stuck")
        }
    }

    /// A suggestion's words: what to do, why, and the button that does it.
    struct Suggestion: Hashable {
        var title: String
        var detail: String
        var button: String
    }

    /// What a week's suggestion says, in the lifter's unit.
    /// - Parameter projected: where the lift ends at its own pace, for one about a goal.
    static func suggestion(_ item: CheckInHighlight, projected: GoalSet? = nil) -> Suggestion {
        let lift = item.exerciseId.map(Catalog.name) ?? ""
        let group = item.group.map { PlanReview.name($0).lowercased() } ?? ""
        let shown = item.set.map(set) ?? ""
        let held = HouseText.sets(item.from ?? 0)
        let change = abs(setChange(item))
        switch item.kind {
        case .muscleAdd:
            return Suggestion(
                title: String(localized: "Add \(setCount(change)) for \(group)"),
                detail: String(
                    localized:
                        "These lifts held for 2 weeks on \(held) sets a week. More work gives them a reason to climb."),
                button: String(localized: "Add \(setCount(change))"))
        case .muscleRemove:
            return Suggestion(
                title: String(localized: "Drop \(setCount(change)) for \(group)"),
                detail: String(
                    localized:
                        "These lifts held on \(held) sets a week while the same weights felt harder. Fewer sets help you recover."
                ),
                button: String(localized: "Drop \(setCount(change))"))
        case .ratingsHarder:
            return Suggestion(
                title: String(localized: "Make next week lighter"),
                detail: harder(by: item.count ?? 1),
                button: String(localized: "Make it lighter"))
        case .goalBehind:
            let ends = projected.map { String(localized: " At its pace now it ends near \(set($0)).") } ?? ""
            return Suggestion(
                title: String(localized: "Move your \(lift) goal"),
                detail: behind(by: item.count ?? 1, goal: shown) + ends,
                button: String(localized: "Change the goal"))
        case .goalReachedEarly:
            return Suggestion(
                title: String(localized: "Raise your \(lift) goal"),
                detail: String(localized: "You hit \(shown) with weeks to spare."),
                button: String(localized: "Raise the goal"))
        case .shortWeek:
            return Suggestion(
                title: String(localized: "Add a week"),
                detail: String(localized: "Two short weeks in a row. One more week finishes the program as planned."),
                button: String(localized: "Add a week"))
        // Neither changes the program, so neither is ever suggested.
        case .stalled, .record:
            return Suggestion(title: lift, detail: shown, button: String(localized: "See"))
        }
    }

    /// "The same weights felt about 1 RPE harder…", or how many fewer reps a first-year lifter has left.
    static func harder(by count: Int, effort: EffortScale = .current) -> String {
        guard effort == .repsLeft else {
            return String(
                localized:
                    "The same weights felt about \(count) RPE harder across your lifts. A lighter week now lets fatigue clear."
            )
        }
        return String(
            localized: "You finish sets with about \(count) fewer left. A lighter week now lets fatigue clear.")
    }

    /// Sets a week a muscle's suggestion adds (+) or drops (−): at least one.
    static func setChange(_ item: CheckInHighlight) -> Int {
        guard let from = item.from, let to = item.to, from != to else { return 0 }
        let change = max(1, Int(abs(to - from).rounded()))
        return to > from ? change : -change
    }

    private static func behind(by weeks: Int, goal: String) -> String {
        weeks == 1
            ? String(localized: "It is a week behind \(goal).")
            : String(localized: "It is \(weeks) weeks behind \(goal).")
    }

    private static func setCount(_ count: Int) -> String {
        count == 1 ? String(localized: "1 set") : String(localized: "\(count) sets")
    }

    /// "Needs about 3 lb a week · this lift climbs 2 lb a week".
    static func pace(needed: Double?, own: Double?) -> String? {
        guard let needed else { return nil }
        let need = String(localized: "Needs \(loadLabel(max(0, needed), whole: true)) a week")
        guard let own else { return need }
        return String(localized: "\(need) · this lift climbs \(loadLabel(max(0, own), whole: true)) a week")
    }
}
