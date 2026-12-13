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
    /// Delete everything on this phone, once the server has deleted the
    /// account. The tabs close first so no screen reads a deleted row.
    case deleteAccount
    /// Delete this phone's workouts, programs and reports, once the server has
    /// deleted its copy. The tabs close and reopen on Home, so no screen reads
    /// a deleted row.
    case deleteAllData
}
