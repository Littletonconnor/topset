import AppIntents

/// Starts the rest timer from Siri or Shortcuts, with the app closed.
public nonisolated struct StartRestIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Start rest"
    public static let description = IntentDescription("Starts the rest timer for the lift you're on.")

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = await MainActor.run { LiveWorkoutActions.shared.startRest() }
        return .result(dialog: "\(reply)")
    }
}
