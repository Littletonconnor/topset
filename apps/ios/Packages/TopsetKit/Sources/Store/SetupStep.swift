/// What is left of onboarding once the lifter's record exists. The athlete
/// keeps the step to reopen on, so quitting mid-way resumes there. Setup asks
/// only what the first workout needs: the week, the gym, Apple Health,
/// notifications, an AI and old history each wait for the moment they help.
public enum SetupStep: String, Codable, CaseIterable, Sendable {
    /// The goal and experience again, from Show the welcome again. A new
    /// lifter answers it before they have a record, so setup never resumes here for them.
    case aboutYou = "about_you"
    case firstProgram = "first_program"

    /// The step after this one; nil after the last.
    public var next: SetupStep? {
        switch self {
        case .aboutYou: .firstProgram
        case .firstProgram: nil
        }
    }
}
