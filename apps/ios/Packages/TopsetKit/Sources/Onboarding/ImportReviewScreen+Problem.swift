import Store
import SwiftUI

extension ImportReviewScreen {
    /// What the lifter does next, as a title.
    static func title(_ problem: HistoryFile.Problem) -> LocalizedStringKey {
        switch problem {
        case .noWorkoutSheet: "Export your workout log"
        case .empty, .unknownFormat: "Choose a workout export"
        }
    }

    /// What to do next, without blame: which file to export, and from where.
    static func detail(_ problem: HistoryFile.Problem) -> LocalizedStringKey {
        switch problem {
        case .noWorkoutSheet:
            "This spreadsheet holds other data. In MacroFactor, choose More › Data Export › Granular Export › Export Workout Log."
        case .empty:
            "Export again once your old app has a workout logged in it."
        case .unknownFormat:
            "Topset reads workout exports from MacroFactor, Strong, Hevy and Fitbod, as Excel or CSV files, and any CSV with a row per set."
        }
    }
}
