import Contracts

/// Finding people, asking them or a friend's friend to be friends, and answering someone who asked. Only the lifter's own session reaches them.
extension TopsetAPI {
    /// How many lifters there are, and everyone by name. Refused while Find people is off for this lifter.
    public func findPeople() async throws -> FindPeopleRecord {
        try await fetch(.findPeople, as: FindPeopleRecord.self)
    }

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

    /// Who sent a workout link, for "Ask Sam to be friends?".
    public func workoutSender(code: String) async throws -> WorkoutSenderRecord {
        try await fetch(.getWorkoutSender(code: code), as: WorkoutSenderRecord.self)
    }

    /// Asks whoever sent a workout link. If they already asked the lifter, it makes the friendship.
    public func askWorkoutSender(code: String) async throws {
        try await send(.askWorkoutSender(code: code))
    }
}
