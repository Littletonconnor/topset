import Contracts

/// The words onboarding, Settings and the program builder show for each way
/// weights go up, kept in one place so every screen says the same thing.
extension PlanProgression.Kind {
    public var title: String {
        switch self {
        case .double: "Double progression"
        case .fixed: "Fixed"
        case .ai: "Let my AI adjust"
        }
    }

    public var detail: String {
        switch self {
        case .double: "Hit the top of the rep range on every set, and next time adds weight. Otherwise, add reps."
        case .fixed: "Weights stay put until you change them."
        case .ai: "Your AI proposes new weights each week as drafts. Without one, double progression carries on."
        }
    }
}
