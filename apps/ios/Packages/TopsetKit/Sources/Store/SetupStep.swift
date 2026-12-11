/// The skippable onboarding steps after the two required questions, in order.
/// The athlete keeps the one to reopen on, so quitting mid-way resumes there.
public enum SetupStep: String, Codable, CaseIterable, Sendable {
    case week
    case gym
    case progression
    case health
    case notifications
    case connectAI = "connect_ai"
    case importHistory = "import"
    case firstProgram = "first_program"

    public static let first = SetupStep.week

    /// The step after this one; nil after the last.
    public var next: SetupStep? {
        let all = Self.allCases
        guard let index = all.firstIndex(of: self), index + 1 < all.count else { return nil }
        return all[index + 1]
    }
}
