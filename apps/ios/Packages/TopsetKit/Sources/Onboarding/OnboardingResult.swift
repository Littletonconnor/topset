/// Where onboarding hands over once setup is finished, from the first-program
/// step. `AppFeature` opens it.
public enum OnboardingResult: Hashable, Sendable {
    /// Open the program builder.
    case buildProgram
    /// Open Ask your AI.
    case askAI
    /// Just go Home and log a workout.
    case home
}
