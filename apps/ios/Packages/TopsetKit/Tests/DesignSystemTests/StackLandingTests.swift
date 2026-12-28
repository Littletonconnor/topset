import Testing

@testable import DesignSystem

@Suite("Plates landing on their stacks")
struct StackLandingTests {
    private func landing(_ progress: Double) -> StackLanding {
        StackLanding(before: [2, 0], done: [3, 2], progress: progress)
    }

    @Test("plates that were there stay put, and new ones fall from the first week on")
    func order() {
        #expect(landing(0).height(week: 1, place: 1) == 0)
        #expect(landing(0).height(week: 1, place: 2) == 1)
        let half = landing(0.45)
        #expect(half.height(week: 1, place: 2) < half.height(week: 2, place: 1))
    }

    @Test("every plate rests at the end")
    func rest() {
        for (week, place) in [(1, 2), (2, 0), (2, 1)] { #expect(landing(1).height(week: week, place: place) == 0) }
    }

    @Test("a week off the end has no plates to fall")
    func outside() { #expect(landing(0).height(week: 3, place: 0) == 0) }
}
