import Store

/// What Settings asks `AppFeature` to do: open a screen another feature owns,
/// or delete the account.
public enum SettingsRoute: Hashable, Sendable {
    /// Connect your AI: choose an app, steps, connected.
    case connectAI
    /// Connect your AI, straight to one app's steps.
    case connect(AIClient)
    /// Bring in history from Strong, Hevy or a CSV.
    case importHistory
    /// Every version of every program, from you or your AI, with Undo.
    case changeLog
    /// Delete the account and everything on this phone, once confirmed. The
    /// tabs close first so no screen reads a deleted row.
    case deleteAccount
}
