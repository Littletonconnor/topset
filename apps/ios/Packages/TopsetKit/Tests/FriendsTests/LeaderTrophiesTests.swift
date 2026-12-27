import Contracts
import DesignSystem
import Testing

@testable import Friends

@Suite("The leaderboard's podium")
struct LeaderTrophiesTests {
    private typealias Sample = LeaderboardSample

    @Test("stands first in the middle, second on the left")
    func order() {
        let three = Sample.leaders([
            Sample.leader("Sam", won: 1), Sample.leader("Jo", won: 3), Sample.leader("Maya", won: 2),
            Sample.leader("Riley"),
        ])
        #expect(LeaderPodium.blocks(three.trophies).map(\.id) == ["Maya", "Jo", "Sam"])
        let two = Sample.leaders([Sample.leader("Sam", won: 1), Sample.leader("Jo", won: 3)])
        #expect(LeaderPodium.blocks(two.trophies).map(\.id) == ["Jo", "Sam"])
    }
}
