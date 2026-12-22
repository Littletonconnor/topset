import AppIntents

/// Ends the rest timer from Siri or Shortcuts, with the app closed.
public nonisolated struct SkipRestIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Skip rest"
    public static let description = IntentDescription("Ends the rest timer and names your next set.")

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = await MainActor.run { LiveWorkoutActions.shared.skipRest() }
        return .result(dialog: "\(reply)")
    }
}
