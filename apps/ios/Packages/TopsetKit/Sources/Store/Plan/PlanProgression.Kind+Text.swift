import Contracts
import Training

/// The words onboarding, Settings and the program builder show for each way
/// weights go up, kept in one place so every screen says the same thing.
extension PlanProgression.Kind {
    public var title: String {
        switch self {
        case .double: "Add reps, then weight"
        case .fixed: "Fixed"
        case .ai: "Let my AI adjust"
        }
    }

    public var detail: String {
        switch self {
        case .double: "Same weight until every set hits the top of the rep range. Then more weight."
        case .fixed: "Weights stay where you set them."
        case .ai:
            "Your AI proposes new weights to review. After \(aiFallbackDays) days without one, you add reps, then weight."
        }
    }
}
