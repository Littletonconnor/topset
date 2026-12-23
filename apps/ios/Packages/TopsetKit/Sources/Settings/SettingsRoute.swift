import Store

/// What Settings asks `AppFeature` to do: open a screen another feature owns,
/// or sign out or delete the account.
public enum SettingsRoute: Hashable, Sendable {
    /// Connect your AI: choose an app, steps, connected.
    case connectAI
    /// Connect your AI, straight to one app's steps.
    case connect(AIClient)
    /// Sign in, for a lifter who started without an account.
    case signIn
    /// Bring in history from Strong, Hevy or a CSV.
    case importHistory
    /// Every version of every program, from you or your AI, with Undo.
    case changeLog
    /// Add friends: your link, QR code and what friends see.
    case friends
    /// The guide's practice pages again, from You › Guide.
    case practice
    /// Delete everything on this phone, once the server has deleted the
    /// account. The tabs close first so no screen reads a deleted row.
    case deleteAccount
    /// Sign out: delete everything on this phone and open sign-in. The
    /// account and everything synced to it stay on the server.
    case signOut
    /// Delete this phone's workouts, programs and reports, once the server has
    /// deleted its copy. The tabs close and reopen on Home, so no screen reads
    /// a deleted row.
    case deleteAllData
}
