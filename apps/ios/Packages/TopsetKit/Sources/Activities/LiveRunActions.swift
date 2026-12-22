/// What the run's Live Activity button does. The intent runs in the app's own
/// process, so the app installs this at launch. Unset in the widget
/// extension, where the intent never runs.
@MainActor
public final class LiveRunActions {
    public static let shared = LiveRunActions()

    /// Pauses or resumes the run, once one the app closed on is back.
    public var setPaused: (Bool) async -> Void = { _ in }

    /// Called by the button's intent, from off the main actor.
    func pause(_ paused: Bool) async { await setPaused(paused) }

    private init() {}
}
