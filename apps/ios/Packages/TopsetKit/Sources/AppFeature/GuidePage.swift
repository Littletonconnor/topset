import Store

/// The practice pages, in order. Each is one thing to do on the app's own screen.
enum GuidePage: String, CaseIterable {
    case log, rate, weight, swap, race, draft

    /// The pages this lifter sees.
    /// - Parameters:
    ///   - fixedWeights: they keep the same weight every time, so nothing goes up.
    ///   - hasAI: an AI is connected, so its drafts are worth a page. Nobody
    ///     is told about one they haven't connected.
    ///   - hasRace: opened from You, once there may be a friend to race.
    static func pages(fixedWeights: Bool, hasAI: Bool, hasRace: Bool) -> [GuidePage] {
        allCases.filter { page in
            switch page {
            case .weight: !fixedWeights
            case .draft: hasAI
            case .race: hasRace
            case .log, .rate, .swap: true
            }
        }
    }

    /// The practice this page runs on.
    /// Log and rate share one workout, so the set logged on the first is the
    /// one rated on the second.
    func scene(author: String) -> PracticeStage.Scene {
        switch self {
        case .log, .rate: .workout
        case .weight: .finished
        case .swap: .swap
        case .race: .friends
        case .draft: .draft(author: author)
        }
    }
}
