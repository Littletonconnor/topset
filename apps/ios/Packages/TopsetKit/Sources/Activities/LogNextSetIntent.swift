import AppIntents

/// Log set on the Live Activity: logs the next set without opening the app. It
/// says nothing, because the activity itself shows the set and the rest;
/// `LogSetIntent` is the one that answers.
public nonisolated struct LogNextSetIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Log the next set"
    public static let description = IntentDescription("Logs the next set of the running workout as planned.")
    public static let isDiscoverable = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        _ = await MainActor.run { LiveWorkoutActions.shared.logNextSet() }
        return .result()
    }
}
