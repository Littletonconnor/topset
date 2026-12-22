import AppIntents

/// Starts today's workout from Siri, Shortcuts, Control Center or the Action
/// button, and opens it. A workout already running opens again.
public nonisolated struct StartWorkoutIntent: AppIntent {
    public static let title: LocalizedStringResource = "Start workout"
    public static let description = IntentDescription("Opens today's workout, started and ready to log.")
    public static let supportedModes: IntentModes = .foreground

    public init() {}

    public func perform() async throws -> some IntentResult {
        await MainActor.run { LiveWorkoutActions.shared.startWorkout() }
        return .result()
    }
}
