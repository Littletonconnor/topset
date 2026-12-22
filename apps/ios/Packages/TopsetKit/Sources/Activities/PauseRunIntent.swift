import AppIntents

/// Pause on the run's Live Activity, without opening the app. Pause and Resume
/// are two intents, so a second tap on an old button changes nothing.
public nonisolated struct PauseRunIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Pause the run"
    public static let description = IntentDescription("Pauses the run or walk being tracked.")
    public static let isDiscoverable = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        await LiveRunActions.shared.setPaused(true)
        return .result()
    }
}
