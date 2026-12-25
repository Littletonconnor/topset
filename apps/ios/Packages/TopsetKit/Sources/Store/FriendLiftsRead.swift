/// How reading friends' workouts on a lift went, so a page with none on the phone says why.
public enum FriendLiftsRead: Equatable, Sendable {
    /// Not answered yet.
    case reading
    /// The phone has what the server has.
    case done
    /// No connection.
    case offline
    case needsAccount
    /// The server was reached and could not answer.
    case failed
}
