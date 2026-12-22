/// What the Live Activity's button, Siri, Shortcuts, Control Center and the
/// Action button do. The intents run in the app's own process, so the app
/// installs these at launch and each one writes through the same calls as the
/// workout screen. Unset in the widget extension, where the intents never run.
@MainActor
public final class LiveWorkoutActions {
    public static let shared = LiveWorkoutActions()

    /// Starts today's workout, or finds the one running, and opens it.
    public var startWorkout: () -> Void = {}
    /// Logs the next planned set as shown, starting the rest timer. Returns what Siri says.
    public var logNextSet: () -> String = { "" }
    /// Starts the rest timer again from its full length. Returns what Siri says.
    public var startRest: () -> String = { "" }
    /// Ends the rest timer. Returns what Siri says.
    public var skipRest: () -> String = { "" }

    private init() {}
}
