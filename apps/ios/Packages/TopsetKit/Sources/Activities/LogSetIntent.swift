import AppIntents

/// Logs the next set as planned from Siri, Shortcuts, Control Center or the
/// Action button, with the app closed, and says what it logged. A Live
/// Activity intent, so iOS runs it in the app, where the database is.
public nonisolated struct LogSetIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Log next set"
    public static let description = IntentDescription(
        "Logs the next set of your workout as planned and starts your rest.")

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = await MainActor.run { LiveWorkoutActions.shared.logNextSet() }
        return .result(dialog: "\(reply)")
    }
}
