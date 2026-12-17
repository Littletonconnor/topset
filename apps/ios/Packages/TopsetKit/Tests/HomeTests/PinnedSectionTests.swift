import Contracts
import Testing

@testable import Home

@MainActor
@Suite("Pinned")
struct PinnedSectionTests {
    private let stack = HomeItemRecord.aiStack(id: "ai", size: .medium)
    private let week = HomeItemRecord.widget(id: "week", size: .small, widget: BuiltInWidget(type: .week))
    private let strength = HomeItemRecord.widget(id: "strength", size: .medium, widget: BuiltInWidget(type: .strength))
    private let records = HomeItemRecord.widget(id: "records", size: .small, widget: BuiltInWidget(type: .records))

    @Test("the AI stack and the week are kept out of Pinned")
    func pinned() {
        #expect([stack, week, strength, records].filter(\.isPinned).map(\.id) == ["strength", "records"])
    }

    @Test("moving a pinned chart swaps it with its shown neighbour and leaves the rest in place")
    func shift() {
        let items = [stack, strength, week, records]
        let shown = items.filter(\.isPinned)
        #expect(
            HomeItemRecord.shift("records", by: -1, in: items, shown: shown).map(\.id)
                == ["ai", "records", "week", "strength"])
        #expect(HomeItemRecord.shift("records", by: 1, in: items, shown: shown) == items)
    }

    @Test("a hidden item between two shown ones is skipped, so the move is visible")
    func shiftSkipsHidden() {
        let cleared = HomeItemRecord.widget(id: "cleared", size: .small, widget: BuiltInWidget(type: .goal))
        let items = [strength, cleared, records]
        #expect(
            HomeItemRecord.shift("records", by: -1, in: items, shown: [strength, records]).map(\.id)
                == ["records", "cleared", "strength"])
    }

    @Test("choosing lifts changes only the Est. max card, keeping at most three")
    func chooseLifts() {
        let four = ["back-squat", "deadlift", "barbell-bench-press", "overhead-press"]
        #expect(
            strength.choosingLifts(four).strengthWidget?.exerciseIDs == Array(four.prefix(3)))
        #expect(records.choosingLifts(four) == records)
        #expect(records.strengthWidget == nil)
    }

    @Test("Edit Pinned's new order keeps the other items where they were")
    func merge() {
        let merged = EditPinnedSheet.merge([records, strength], into: [strength, stack, records])
        #expect(merged.map(\.id) == ["records", "ai", "strength"])
    }
}
