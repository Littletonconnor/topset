import AppIntents

/// Pause and Resume on the run's Live Activity, without opening the app. It
/// says which one was tapped, so a second tap on an old button changes nothing.
public nonisolated struct PauseRunIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Pause or resume the run"
    public static let description = IntentDescription("Pauses or resumes the run or walk being tracked.")
    public static let isDiscoverable = false

    @Parameter(title: "Paused")
    public var paused: Bool

    public init() {}

    public init(paused: Bool) {
        self.paused = paused
    }

    public func perform() async throws -> some IntentResult {
        await LiveRunActions.shared.pause(paused)
        return .result()
    }
}
