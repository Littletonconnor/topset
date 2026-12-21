import Contracts
import Training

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
        case .double: "Add reps at the same load until every set reaches the top of the range, then add load."
        case .fixed: "Loads stay where you set them until you change them."
        case .ai:
            "Your AI proposes new loads to review. Loads hold until it does; after \(aiFallbackDays) days without one, double progression takes over."
        }
    }
}
