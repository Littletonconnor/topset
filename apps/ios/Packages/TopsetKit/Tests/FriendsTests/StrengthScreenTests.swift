import Contracts
import Store
import Testing

@testable import Friends

@MainActor
@Suite("Which lifts have a page on Strength")
struct StrengthScreenTests {
    private func own(_ count: Int) -> OwnStrength {
        OwnStrength(
            lifts: (0..<count).map { OwnStrength.Lift(id: "lift-\($0)", lastDay: "2026-12-20") }, bodyweightLb: nil)
    }

    @Test("the last few trained, the newest first, however many there are")
    func recent() {
        let pages = StrengthLifts.pages(own(300), tab: .empty, found: nil)
        #expect(pages.count == StrengthLifts.recent && pages.first == "lift-0")
    }

    @Test("a lift from search opens first, once")
    func found() {
        #expect(StrengthLifts.pages(own(2), tab: .empty, found: "row") == ["row", "lift-0", "lift-1"])
        #expect(StrengthLifts.pages(own(2), tab: .empty, found: "lift-1") == ["lift-0", "lift-1"])
    }

    @Test("with nothing logged it starts on friends' lifts, or the bench press")
    func empty() {
        let tab = FriendsTabRecord(
            people: [], latest: [], strength: [StrengthBoardRecord(exerciseID: "back-squat", rows: [])])
        #expect(StrengthLifts.pages(own(0), tab: tab, found: nil) == ["back-squat"])
        #expect(StrengthLifts.pages(own(0), tab: .empty, found: nil) == ["barbell-bench-press"])
    }
}
