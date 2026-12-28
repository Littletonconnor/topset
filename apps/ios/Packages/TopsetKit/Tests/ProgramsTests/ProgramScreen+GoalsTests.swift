import Foundation
import Testing

@testable import Programs
@testable import Store

@Suite("Under a program's week")
struct ProgramScreenGoalsTests {
    private let end = DateComponents(calendar: .current, year: 2027, month: 1, day: 17).date ?? .now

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
