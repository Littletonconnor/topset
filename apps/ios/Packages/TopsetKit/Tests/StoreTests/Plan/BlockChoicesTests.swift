import Contracts
import Testing
import Training

@testable import Store

@Suite("Your block")
struct BlockChoicesTests {
    @Test("at most two muscles to bring up, and a second tap takes one off")
    func focus() {
        var block = BlockChoices(goal: .muscle, weekdays: [.mon])
        block.toggle(BlockChoices.Focus.chest)
        block.toggle(BlockChoices.Focus.sideDelts)
        block.toggle(BlockChoices.Focus.calves)
        #expect(block.focus == [.chest, .sideDelts])
        #expect(block.focusText == "Chest and side delts")
        block.toggle(BlockChoices.Focus.chest)
        #expect(block.focus == [.sideDelts])
        #expect(BlockChoices(goal: .muscle, weekdays: []).focusText == nil)
    }

    @Test("length stays 4 to 8 weeks, the last one a deload")
    func length() {
        #expect(BlockChoices(goal: .muscle, weekdays: [.mon], weeks: 12).weeks == 8)
        #expect(BlockChoices(goal: .muscle, weekdays: [.mon], weeks: 2).weeks == 4)
        #expect(BlockChoices(goal: .muscle, weekdays: [.mon]).buildWeeks == 5)
    }

    @Test("days toggle on and off and stay in week order")
    func days() {
        var block = BlockChoices(goal: .muscle, weekdays: [.fri, .mon])
        #expect(block.weekdays == [.mon, .fri])
        block.toggle(Weekday.wed)
        #expect(block.weekdays == [.mon, .wed, .fri])
        block.toggle(Weekday.mon)
        #expect(block.weekdays == [.wed, .fri])
    }
}
