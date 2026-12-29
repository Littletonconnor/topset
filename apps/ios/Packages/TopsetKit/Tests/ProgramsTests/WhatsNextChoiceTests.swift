import Foundation
import Testing

@testable import Programs
@testable import Store

@Suite("What's next?")
struct WhatsNextChoiceTests {
    private func next(weeks: Int = 6, isTest: Bool = false) -> BlockCheckIn {
        let monday = DateComponents(calendar: .current, year: 2027, month: 1, day: 11).date ?? .now
        return BlockCheckIn(
            programID: "prg_1", programName: "Upper Lower", weeks: weeks, isTest: isTest,
            endsOn: monday.addingTimeInterval(-86_400), startsOn: monday)
    }

    @Test("keeping going says how long and whether anything changes")
    func length() {
        #expect(WhatsNextChoice.length(next(), changes: 2) == "6 more weeks, with these changes")
        #expect(WhatsNextChoice.length(next(), changes: 1) == "6 more weeks, with this change")
        #expect(WhatsNextChoice.length(next(), changes: 0) == "6 more weeks, with no changes")
        #expect(WhatsNextChoice.length(next(weeks: 1, isTest: true), changes: 0) == "1 week to test your maxes")
    }

    @Test("it says what happens when the lifter doesn't choose")
    func unanswered() {
        let day = next().startsOn.formatted(.dateTime.weekday(.wide))
        #expect(
            WhatsNextChoice.unanswered(next())
                == "Don’t choose, and Upper Lower starts again \(day) with no changes.")
    }

    @Test("the big line follows the answer picked")
    func words() {
        let day = next().startsOn.formatted(.dateTime.weekday(.wide))
        #expect(WhatsNextChoice.title(keepsGoing: true) == "Keep it going")
        #expect(WhatsNextChoice.detail(next(), keepsGoing: true) == "Same plan from \(day), with new goals.")
        #expect(WhatsNextChoice.detail(next(isTest: true), keepsGoing: true) == "Test your maxes from \(day).")
    }
}
