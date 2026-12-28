import Foundation
import Store

/// The practice pages, in order. Each is one thing to do on the app's own screen.
enum GuidePage: String, CaseIterable {
    /// How to do the lift, for someone who may never have.
    case form
    case log, rate, weight, swap, race, draft

    /// The pages this lifter sees.
    /// - Parameters:
    ///   - mayBeNew: in their first year, or they haven't said.
    ///   - fixedWeights: they keep the same weight every time, so nothing goes up.
    ///   - hasAI: an AI is connected, so its drafts are worth a page. Nobody
    ///     is told about one they haven't connected.
    ///   - hasRace: opened from You, once there may be a friend to race.
    static func pages(mayBeNew: Bool, fixedWeights: Bool, hasAI: Bool, hasRace: Bool) -> [GuidePage] {
        allCases.filter { page in
            switch page {
            case .form: mayBeNew
            case .weight: !fixedWeights
            case .draft: hasAI
            case .race: hasRace
            case .log, .rate, .swap: true
            }
        }
    }

    /// The practice this page runs on.
    /// The first three share one workout, so the set logged on one is the
    /// one rated on the next.
    func scene(author: String) -> PracticeStage.Scene {
        switch self {
        case .form, .log, .rate: .workout
        case .weight: .finished
        case .swap: .swap
        case .race: .friends
        case .draft: .draft(author: author)
        }
    }

    /// What its plate says at the end, ten letters at most.
    var plate: String {
        switch self {
        case .form: String(localized: "How to")
        case .log: String(localized: "Log")
        case .rate: String(localized: "Rate")
        case .weight: String(localized: "Weight")
        case .swap: String(localized: "Swap")
        case .race: String(localized: "Challenge")
        case .draft: String(localized: "Review")
        }
    }
}
