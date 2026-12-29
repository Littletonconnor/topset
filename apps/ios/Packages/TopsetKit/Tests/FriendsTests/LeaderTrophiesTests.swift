import Contracts
import Testing

@testable import DesignSystem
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

    @Test("the blocks say who, or how many where no list under them does")
    func labels() {
        let two = Sample.leaders([Sample.leader("Sam"), Sample.leader("Jo", won: 3)]).trophies
        #expect(LeaderPodium.blocks(two, named: true).map(\.label) == ["Jo", "You"])
        #expect(LeaderPodium.blocks(two).map(\.label) == ["3", ""])
    }

    @Test("a long line of plates gives way to the name and the count beside it")
    func plates() {
        let two = Sample.leaders([Sample.leader("Sam", won: 9), Sample.leader("Jo", won: 171)]).trophies
        #expect(two.map { TrophyPlates(trophies: $0.person.trophies).kinds.count } == [4, 9])
    }

    @Test("before anyone has won, everyone stands by the first trophy with the lifter first")
    func first() {
        let none = Sample.leaders([Sample.leader("Jo"), Sample.leader("Maya"), Sample.leader("Sam")])
        #expect(LeaderPodium.everyone(none.trophies) == ["Sam", "Jo", "Maya"])
    }

    @Test("someone with none stands on the lowest block with no cup")
    func without() {
        let two = Sample.leaders([Sample.leader("Sam"), Sample.leader("Jo", won: 1)])
        let mine = LeaderPodium.blocks(two.trophies).first { $0.id == "Sam" }
        #expect(mine?.mark == nil)
        #expect(mine?.place == 3)
    }
}
