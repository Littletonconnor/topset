/// What the run's Live Activity button does. Its intents run in the app's own
/// process, so the app installs this at launch. Unset in the widget
/// extension, where the intents never run.
@MainActor
public final class LiveRunActions {
    public static let shared = LiveRunActions()

    /// Pauses or resumes the run, once one the app closed on is back.
    public var setPaused: @MainActor (Bool) async -> Void = { _ in }

    private init() {}
}
