import Foundation
import Store

/// Today's card after time away: the welcome, and what is easier about the workout.
extension TodayCard {
    static var welcome: String { String(localized: "Good to have you back") }

    /// What is easier about the workout listed, and nothing once the lifter asks for every set.
    var easyLine: String? {
        guard today.lineupDay != nil, opening?.isEasy == true else { return nil }
        if case .back(let layoff, _) = today, layoff.isFirst {
            return String(localized: "Two sets of each lift to start.")
        }
        if case .back(let layoff, _) = today, !layoff.isLighter {
            return String(localized: "Two sets of each lift today. The weights are where you left them.")
        }
        if case .again = today { return String(localized: "Two sets of each lift today.") }
        return String(localized: "Two sets of each lift this week, a little lighter.")
    }
}
