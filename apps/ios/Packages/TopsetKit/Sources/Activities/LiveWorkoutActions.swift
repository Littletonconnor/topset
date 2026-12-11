/// What the Live Activity's buttons do. The intents run in the app's own
/// process, so the app installs these at launch and each one writes through
/// the same calls as the workout screen. Unset in the widget extension, where
/// the intents never run.
@MainActor
public final class LiveWorkoutActions {
    public static let shared = LiveWorkoutActions()

    /// Logs the next planned set as shown, starting the rest timer.
    public var logNextSet: () -> Void = {}
    /// Adds seconds to the running rest timer.
    public var addRest: (Int) -> Void = { _ in }

    private init() {}
}
