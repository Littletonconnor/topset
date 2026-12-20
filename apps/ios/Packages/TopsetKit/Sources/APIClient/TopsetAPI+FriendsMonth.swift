import Contracts
import Foundation

extension TopsetAPI {
    /// Friends in last calendar month, with three awards, for the month recap.
    public func friendsMonth() async throws -> FriendsMonthRecord {
        try await fetch(.getFriendsMonth, as: FriendsMonthRecord.self)
    }
}
