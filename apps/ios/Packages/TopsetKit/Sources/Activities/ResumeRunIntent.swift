import AppIntents

/// Resume on a paused run's Live Activity, without opening the app.
public nonisolated struct ResumeRunIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Resume the run"
    public static let description = IntentDescription("Resumes the run or walk being tracked.")
    public static let isDiscoverable = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        await LiveRunActions.shared.setPaused(false)
        return .result()
    }
}
