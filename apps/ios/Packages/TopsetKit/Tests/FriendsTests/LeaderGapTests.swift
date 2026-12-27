import Contracts
import Testing

@testable import Friends

@Suite("How the lifter stands")
struct LeaderGapTests {
    private func gap(_ counts: [(String, Int)]) -> LeaderGap? {
        LeaderGap(LeaderboardSample.leaders(counts.map { LeaderboardSample.leader($0.0, won: $0.1) }).trophies)
    }

    @Test("names the nearest one above, not whoever leads")
    func behind() {
        guard case .behind(let count, let above)? = gap([("Sam", 1), ("Jo", 9), ("Maya", 3)]) else {
            Issue.record("not behind")
            return
        }
        #expect(count == 2)
        #expect(above.id == "Maya")
    }

    @Test("says by how much the lifter leads, or that they are level")
    func ahead() {
        guard case .ahead(3, let next)? = gap([("Sam", 5), ("Jo", 2)]) else {
            Issue.record("not ahead")
            return
        }
        #expect(next.id == "Jo")
        guard case .level(let other)? = gap([("Sam", 5), ("Jo", 5)]) else {
            Issue.record("not level")
            return
        }
        #expect(other.id == "Jo")
    }

    @Test("is open until somebody wins one")
    func open() {
        #expect(gap([("Sam", 0), ("Jo", 0)]) == .open)
        #expect(LeaderGap([]) == nil)
    }

    @Test("gives whoever leads when the lifter isn't ranked")
    func others() {
        let ranked = LeaderboardSample.leaders([
            LeaderboardSample.leader("Sam", weeks: nil), LeaderboardSample.leader("Jo"),
        ]).weeks
        #expect(LeaderGap(ranked) == ranked.first.map { .others(lead: $0) })
    }
}
