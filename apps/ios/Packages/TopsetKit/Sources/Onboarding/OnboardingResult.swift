/// Where onboarding hands over once setup is finished, from the first-program
/// step. `AppFeature` opens it, after the guide. The raw value is kept while the
/// guide runs, in case the app is closed on the way.
public enum OnboardingResult: String, Hashable, Sendable {
    /// Ask what they want most and open the ready-made program for it.
    case buildForMe
    /// Open the program builder.
    case buildProgram
    /// Open Ask your AI.
    case askAI
    /// Just go Home and log a workout.
    case home
}
