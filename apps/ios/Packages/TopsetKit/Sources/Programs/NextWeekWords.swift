import Foundation
import Store
import Training

/// What to do next week when nothing needs changing: a lighter week, the
/// workouts missed, the same again, or a muscle to train too.
struct NextWeekWords: Equatable {
    let title: String
    let detail: String
    var symbol = "checkmark.circle.fill"
    /// Nothing is in the way, so the symbol is green.
    var isGood = false
    /// The lift that pictures it, in place of a symbol.
    var lift: String?

    init(_ week: WeeklyCheckIn) {
        if let missing = week.leftOut {
            title = String(localized: "Train your \(Self.name(missing.group)) too")
            detail = String(
                localized:
                    "\(missing.sets) sets for \(Self.name(missing.trained)) this week, none for \(Self.name(missing.group))"
            )
            lift = missing.group.liftID
        } else if week.isNextLighter {
            title = String(localized: "A lighter week")
            detail = String(localized: "Fewer sets and less weight, so you start fresh after it.")
            symbol = "arrow.down.right"
        } else if week.hasProgram, week.daysDone < week.daysPlanned {
            title =
                week.daysPlanned == 1
                ? String(localized: "Get your workout in")
                : String(localized: "Get all \(week.daysPlanned) workouts in")
            detail = String(localized: "Showing up moves your lifts more than any other change.")
            symbol = "calendar"
        } else if week.gains.isEmpty {
            title = week.hasProgram ? String(localized: "Same plan") : String(localized: "Do it again")
            detail = String(localized: "Each lift opens at the weight to beat.")
        } else {
            title = week.hasProgram ? String(localized: "Change nothing") : String(localized: "Do it again")
            detail =
                week.hasProgram
                ? String(localized: "It’s working. Same plan, new weights.")
                : String(localized: "It’s working. Each lift opens at the weight to beat.")
            isGood = true
        }
    }

    private static func name(_ group: MuscleGroup) -> String { PlanReview.name(group).lowercased() }
}
