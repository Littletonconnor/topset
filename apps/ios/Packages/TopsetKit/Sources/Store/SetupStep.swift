import Training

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

    /// The step after this one for a lifter: a new lifter skips the gym and
    /// how weights go up, which start on sensible defaults and stay in You.
    /// Without an account there is nothing for an AI to reach, so Connect
    /// your AI waits until the lifter signs in.
    public func next(for experience: Experience, hasAccount: Bool = true) -> SetupStep? {
        var step = next
        while let skipped = step,
            (experience == .new && Self.skippedWhenNew.contains(skipped)) || (!hasAccount && skipped == .connectAI)
        {
            step = skipped.next
        }
        return step
    }

    static let skippedWhenNew: Set<SetupStep> = [.gym, .progression]
}
