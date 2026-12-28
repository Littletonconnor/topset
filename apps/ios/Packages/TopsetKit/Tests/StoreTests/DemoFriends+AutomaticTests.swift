import Contracts
import Foundation
import Testing

@testable import Store

@MainActor
@Suite("Demo seed: automatic challenges")
struct DemoFriendsAutomaticTests {
    @Test("has all five, three of them running with the lifter in them, and one friend's ask")
    func automatic() throws {
        let record = try #require(DemoFriends(now: .now).automatic)
        #expect(record.challenges.map(\.kind) == AutomaticChallengesRecord.Kind.allCases)
        let on = record.challenges.filter(\.on)
        #expect(on.count == 3)
        #expect(on.allSatisfy { $0.now?.standings.contains { $0.me } == true })
        #expect(record.challenges.filter { !$0.answered }.map(\.kind) == [.fastestMile])
        #expect(record.wins.isEmpty)
        #expect(DemoFriends(now: .now).automaticWon?.wins.first?.weeksWon == 3)
    }
}
