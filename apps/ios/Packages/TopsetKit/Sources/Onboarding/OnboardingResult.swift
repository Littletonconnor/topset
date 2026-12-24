/// Where onboarding hands over once setup is finished, from the first-program
/// step. `AppFeature` opens it over the tabs.
public enum OnboardingResult: Hashable, Sendable {
    /// Ask what they want most and open the ready-made program for it.
    case buildForMe
    /// Open the program builder.
    case buildProgram
    /// Open Ask your AI.
    case askAI
    /// Open an empty workout and log the first set.
    case workout
    /// Back to Today, for someone who has trained here already.
    case home
}
