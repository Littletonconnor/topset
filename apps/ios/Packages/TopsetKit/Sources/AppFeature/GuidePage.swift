import Store

/// The pages of the first-day guide, in order. Each is one thing to do on the
/// app's own screen. The raw value is what a closed app reopens on.
enum GuidePage: String, CaseIterable {
    case log, rate, weight, swap, challenge, draft, today

    /// Where a guide closed halfway reopens, or the page a debug build
    /// launched with `-TopsetScreen guide-<page>` asks for; nil with no guide running.
    static var reopened: GuidePage? {
        (ScreenTour.page(in: "guide") ?? GuideProgress().page).flatMap(GuidePage.init(rawValue:))
    }

    /// The pages this lifter sees.
    /// - Parameters:
    ///   - fixedWeights: they keep the same weight every time, so nothing goes up.
    ///   - hasAI: an AI is connected, so its drafts are worth a page. Nobody
    ///     is told about one they haven't connected.
    ///   - replaying: opened from You, where Today isn't new.
    static func pages(fixedWeights: Bool, hasAI: Bool, replaying: Bool) -> [GuidePage] {
        allCases.filter { page in
            switch page {
            case .weight: !fixedWeights
            case .draft: hasAI
            case .today: !replaying
            case .log, .rate, .swap, .challenge: true
            }
        }
    }

    /// The practice this page runs on; nil on Today, which is the real app.
    /// Log and rate share one workout, so the set logged on the first is the
    /// one rated on the second.
    func scene(author: String) -> PracticeStage.Scene? {
        switch self {
        case .log, .rate: .workout
        case .weight: .finished
        case .swap: .swap
        case .challenge: .friends
        case .draft: .draft(author: author)
        case .today: nil
        }
    }
}
