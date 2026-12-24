import Foundation
import Testing

@testable import Programs
@testable import Store

@Suite("Under a program's week")
struct ProgramScreenGoalsTests {
    private let end = DateComponents(calendar: .current, year: 2027, month: 1, day: 17).date ?? .now

    @Test("the Goals row says how many are on pace once a week has finished, the lifts before that")
    func goals() {
        let lifts = ["Back Squat", "Deadlift"]
        let before = ProgramScreen.goalsLine(names: lifts, pace: nil, by: end)
        #expect(before.hasPrefix("Back Squat and Deadlift · by "))
        #expect(before.contains("17"))
        #expect(
            ProgramScreen.goalsLine(names: lifts, pace: "1 of 2 on pace", by: end).hasPrefix("1 of 2 on pace · by "))
    }

    @Test("before any goal is set, the row says what it sets")
    func noGoals() {
        #expect(ProgramScreen.goalsLine(names: [], pace: nil, by: nil) == "A set to hit on each main lift")
    }

    @Test("the last week's row asks, then says what the lifter chose")
    func whatsNext() {
        let next = BlockCheckIn(
            programID: "prg_1", programName: "Upper Lower", weeks: 6, endsOn: end,
            startsOn: end.addingTimeInterval(86_400))
        let now = end.addingTimeInterval(-2 * 86_400)
        let endDay = end.formatted(.dateTime.weekday(.wide))
        #expect(ProgramScreen.nextLine(next, answered: false, now: now) == "Upper Lower ends \(endDay)")
        #expect(ProgramScreen.nextLine(next, answered: true, now: now).hasPrefix("Upper Lower keeps going "))
    }
}
