import Foundation
import Store

/// The practice pages, in order. Each is one thing to do on the app's own screen.
enum GuidePage: String, CaseIterable {
    /// How to do the lift, for someone who may never have.
    case form
    case log, rate, weight, swap, race, draft

    /// What decides which pages a lifter sees.
    struct Reader {
        /// In their first year, or they haven't said.
        var mayBeNew = false
        /// They are asked how hard a set was, which Settings can turn off.
        var ratesSets = true
        /// They keep the same weight every time, so nothing goes up.
        var fixedWeights = false
        /// An AI is connected, so its drafts are worth a page. Nobody is told
        /// about one they haven't connected.
        var hasAI = false
        /// Opened from You, once there may be a friend to race.
        var hasRace = false
    }

    /// The pages this lifter sees.
    static func pages(for reader: Reader) -> [GuidePage] {
        allCases.filter { page in
            switch page {
            case .form: reader.mayBeNew
            case .rate: reader.ratesSets
            case .weight: !reader.fixedWeights
            case .draft: reader.hasAI
            case .race: reader.hasRace
            case .log, .swap: true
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
