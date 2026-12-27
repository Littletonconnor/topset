import Contracts
import Foundation

extension TopsetAPI {
    /// Challenges won, records, weeks finished and new bests across the lifter and their friends.
    public func friendLeaderboard() async throws -> FriendLeaderboardRecord {
        try await fetch(.getFriendLeaderboard, as: FriendLeaderboardRecord.self)
    }
}
