import Store
import Testing

@testable import Friends

@MainActor
@Suite("Search on the Strength screen")
struct StrengthSearchTests {
    private let own = ["barbell-bench-press", "back-squat", "leg-press"].map {
        OwnStrength.Lift(id: $0, lastDay: "2026-12-20")
    }

    @Test("their own lifts come first, then the catalog's, and none is in both")
    func results() {
        let results = StrengthSearch.results("bench press", own: own)
        #expect(results.own.map(\.id) == ["barbell-bench-press"])
        #expect(!results.more.isEmpty)
        #expect(!results.more.contains { $0.id == "barbell-bench-press" })
    }

    @Test("nothing without a strength to compare is found, such as a run")
    func noCardio() {
        #expect(StrengthSearch.results("treadmill run", own: own).more.allSatisfy { OwnStrength.compares($0) })
    }

    @Test("their lifts are counted by muscle, leaving out muscles they never train")
    func muscles() {
        let muscles = StrengthSearch.muscles(own)
        #expect(muscles.map(\.muscle) == [.chest, .legs])
        #expect(muscles.map(\.count) == [1, 2])
    }

    @Test("with nothing logged the nine lifts with levels are there to pick")
    func start() {
        #expect(StrengthSearch.withLevels.count == 9)
    }
}
