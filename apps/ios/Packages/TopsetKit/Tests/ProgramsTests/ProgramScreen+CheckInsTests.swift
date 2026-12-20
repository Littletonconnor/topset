import Foundation
import Testing

@testable import Programs

@Suite("Program block rows")
struct ProgramScreenCheckInsTests {
    @Test("the Goals row names the lifts and the block's last day")
    func goals() {
        let end = DateComponents(calendar: .current, year: 2027, month: 1, day: 17).date ?? .now
        let line = ProgramScreen.goalsLine(names: ["Back Squat", "Deadlift"], by: end)
        #expect(line.hasPrefix("Back Squat and Deadlift · by "))
        #expect(line.contains("17"))
    }

    @Test("before any goal is set, the row says what it sets")
    func noGoals() {
        #expect(ProgramScreen.goalsLine(names: [], by: nil) == "A set to hit on each main lift")
    }

    @Test("the Check-ins row names the newest week")
    func checkIns() {
        #expect(ProgramScreen.checkInsLine([3, 2, 1]) == "Week 3 is the latest")
        #expect(ProgramScreen.checkInsLine([]).isEmpty)
    }
}
