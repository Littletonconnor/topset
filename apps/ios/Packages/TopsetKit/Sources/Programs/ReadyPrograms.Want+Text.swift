import DesignSystem
import Foundation
import Training

/// The first question's answers, in the lifter's words.
extension ReadyPrograms.Want {
    /// "Muscle all over".
    var title: String {
        switch self {
        case .muscle: String(localized: "Muscle all over")
        case .strength: String(localized: "Stronger big lifts")
        case .glutes: String(localized: "Glutes and legs")
        case .upper: String(localized: "Chest, shoulders, arms")
        case .lessTime: String(localized: "The most from less time")
        }
    }

    var detail: String {
        switch self {
        case .muscle: String(localized: "Every muscle grows together")
        case .strength: String(localized: "Squat, bench, deadlift and press")
        case .glutes: String(localized: "Lower body leads the week")
        case .upper: String(localized: "Upper body leads the week")
        case .lessTime: String(localized: "Two full-body workouts a week")
        }
    }

    /// The lift drawn beside it.
    var drawing: String {
        switch self {
        case .muscle: "barbell-bench-press"
        case .strength: "deadlift"
        case .glutes: "barbell-hip-thrust"
        case .upper: "cable-lateral-raise"
        case .lessTime: "goblet-squat"
        }
    }

    /// In on the muscles it trains.
    var closeUp: CloseUp {
        switch self {
        case .muscle: CloseUp(across: 0.78, share: 1.36, sink: 0.31)
        case .strength: CloseUp(across: 0.81, share: 1.12, sink: 0.1)
        case .glutes: CloseUp(across: 0.77, share: 1.42, sink: 0.21)
        case .upper: CloseUp(across: 0.77, share: 1.53, sink: 0.53)
        case .lessTime: CloseUp(across: 0.81, share: 1.41, sink: 0.41)
        }
    }
}
