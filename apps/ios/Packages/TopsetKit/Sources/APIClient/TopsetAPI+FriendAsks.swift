/// Asking a friend's friend to be friends, and answering someone who asked. Only the lifter's own session reaches them.
extension TopsetAPI {
    /// Asks. If they already asked the lifter, it makes the friendship.
    public func askFriend(_ id: String) async throws {
        try await send(.askFriend(id: id))
    }

    /// Says yes: friends, both ways.
    public func acceptFriendAsk(_ id: String) async throws {
        try await send(.acceptFriendAsk(id: id))
    }

    /// Says no. They aren't told.
    public func declineFriendAsk(_ id: String) async throws {
        try await send(.declineFriendAsk(id: id))
    }
}
