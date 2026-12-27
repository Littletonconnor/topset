import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Demo seed: leaderboard")
struct DemoFriendsLeaderboardTests {
    @Test("has the lifter behind on trophies, a friend who keeps things private, and 13 weeks each")
    func leaderboard() throws {
        let board = try #require(DemoFriends(now: .now).leaderboard)
        #expect(board.people.count { $0.me } == 1)
        #expect(board.people.allSatisfy { $0.weeks == nil || $0.weeks?.count == 13 })
        #expect(board.people.contains { $0.weeks == nil && $0.newBests == nil })
        #expect(Set(board.records.map(\.id)).count == board.records.count)
        #expect(Set(board.records.map(\.kind)) == Set(FriendLeaderboardRecord.RecordKind.allCases))
    }
}
