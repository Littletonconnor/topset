import Store

/// The sheets Home opens itself.
enum HomeSheet: Identifiable {
    case editPinned
    case aiSettings
    case missed(MissedDay)
    case legs(LegsAfterRun)
    case insight(HomeInsight)

    var id: String {
        switch self {
        case .editPinned: "edit-pinned"
        case .aiSettings: "ai"
        case .missed: "missed-day"
        case .legs: "legs-after-run"
        case .insight(let insight): insight.id
        }
    }
}
