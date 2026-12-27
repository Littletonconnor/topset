import Contracts
import Testing

@testable import Friends

@Suite("You beside a friend")
struct BesideScreenTests {
    private typealias Sample = LeaderboardSample

    @Test("shows only what both have, with the better one marked")
    func lines() throws {
        let leaders = Sample.leaders(
            [
                Sample.leader("Sam", weeks: [true, true], bests: 3),
                Sample.leader("Jo", weeks: [true, false], bests: nil),
            ],
            records: [
                Sample.record(.pullUps, [("Jo", 14), ("Sam", 11)]), Sample.record(.fastestMile, [("Jo", 402)]),
            ])
        let me = try #require(leaders.me)
        let lines = BesideLine.all(leaders, me: me, friend: try #require(leaders.person("Jo")))
        #expect(lines.map(\.name) == ["Weeks with the plan finished", "Pull-ups in one set"])
        #expect(lines.map(\.lead) == [.me, .friend])
    }

    @Test("two level stand on blocks as tall as each other, the lifter on the left")
    func paired() {
        let level = Sample.leaders([Sample.leader("Sam", won: 1), Sample.leader("Jo", won: 1)]).trophies.paired()
        #expect(level.map(\.place) == [1, 1])
        let behind = Sample.leaders([Sample.leader("Sam", won: 1), Sample.leader("Jo", won: 2)]).trophies.paired()
        #expect(behind.map(\.id) == ["Sam", "Jo"])
        #expect(behind.map(\.place) == [2, 1])
    }
}
