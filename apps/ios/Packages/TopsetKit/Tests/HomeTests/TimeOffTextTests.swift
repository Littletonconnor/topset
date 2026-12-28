import Foundation
import Store
import Testing

@testable import Home

@Suite("The words after a missed week")
struct TimeOffTextTests {
    private func off(week: Int, now: Int?, done: [Int]) throws -> TimeOff {
        let ends = try #require(LocalDate.date(from: "2027-01-24"))
        return TimeOff(
            week: week, now: now, done: done, ends: ends, endsPickedUp: ends.addingTimeInterval(7 * 86_400))
    }

    @Test("a week missed: which one, what doing it costs, and both answers")
    func missed() throws {
        let off = try off(week: 4, now: 5, done: [4, 4, 4, 0, 0, 0, 0, 0])
        #expect(TimeOffText.title(off) == "You missed week 4")
        #expect(TimeOffText.detail(off) == "Do it now and your program ends January\u{A0}31, not January\u{A0}24.")
        #expect(TimeOffText.pickUp(off) == "Pick up at week 4")
        #expect(TimeOffText.goOn(off) == "Go on to week 5")
        #expect(TimeOffText.pickedUp(off) == "Week 4 starts today")
        #expect(TimeOffText.wentOn(off) == "On to week 5")
    }

    @Test("a week half done starts again")
    func unfinished() throws {
        let off = try off(week: 3, now: 5, done: [4, 4, 2, 0, 0, 0, 0, 0])
        #expect(TimeOffText.title(off) == "Week 3 isn’t finished")
        #expect(TimeOffText.detail(off).hasPrefix("Start it again"))
    }

    @Test("past the last week the other answer ends the program")
    func over() throws {
        let off = try off(week: 7, now: nil, done: [4, 4, 4, 4, 4, 4, 1, 0])
        #expect(TimeOffText.detail(off) == "Start it again and your program ends January\u{A0}31.")
        #expect(TimeOffText.goOn(off) == "Finish the program here")
        #expect(TimeOffText.wentOn(off) == "Program finished")
    }
}
