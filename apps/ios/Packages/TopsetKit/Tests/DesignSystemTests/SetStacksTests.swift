import Testing

@testable import DesignSystem

@Suite("Sets of each workout, as stacks")
@MainActor
struct SetStacksTests {
    private func week(_ sets: [Int]) -> SetStacks {
        SetStacks(sets.enumerated().map { .init(sets: $1, label: "Day \($0 + 1)", isSolid: $0 == 0) })
    }

    @Test("workouts still to come are faint")
    func ahead() {
        #expect(week([2, 2, 3]).ahead == [2, 3])
    }

    @Test("the count says sets until there are too many stacks for the word")
    func count() {
        let sets = SetStacks.Workout(sets: 2, label: "Today", isSolid: true)
        #expect(week([2, 2, 3]).count(sets) == "2 sets")
        #expect(week([2, 2, 2, 2, 2, 3]).count(sets) == "2")
        #expect(week([1]).count(.init(sets: 1, label: "Today", isSolid: true)) == "1 set")
    }
}
