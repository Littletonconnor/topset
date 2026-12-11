import AppIntents

/// +15 s on the Live Activity: more rest without opening the app.
public nonisolated struct AddRestIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Rest 15 seconds more"
    public static let description = IntentDescription("Adds 15 seconds to the running rest timer.")
    public static let isDiscoverable = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        await MainActor.run { LiveWorkoutActions.shared.addRest(15) }
        return .result()
    }
}
