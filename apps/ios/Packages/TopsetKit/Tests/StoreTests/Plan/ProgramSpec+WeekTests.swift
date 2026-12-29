import Contracts
import Testing

@testable import Store

@Suite("A program's week before it starts")
struct ProgramSpecWeekTests {
    private func plan(_ days: Int, weeks: Int, on weekdays: [Weekday] = []) -> ProgramSpec {
        ProgramSpec(
            name: "Block", goal: "muscle", weeks: weeks,
            days: (0..<days).map { index in
                ProgramDay(
                    dayKey: "d\(index)", name: "Day", weekday: weekdays.indices.contains(index) ? weekdays[index] : nil,
                    prescriptions: [
                        Prescription(
                            slotKey: "d\(index).1", exerciseID: "back-squat", sets: 3, reps: WireRange(min: 5, max: 8),
                            target: .rpe)
                    ])
            })
    }

    @Test("days are named by weekday, or in order on any days")
    func names() {
        #expect(plan(2, weeks: 6, on: [.mon, .thu]).weekLifts.map(\.name) == ["Mon", "Thu"])
        #expect(plan(2, weeks: 6).weekLifts.map(\.name) == ["Day 1", "Day 2"])
        #expect(plan(1, weeks: 6).weekLifts.map(\.exerciseID) == ["back-squat"])
    }

    @Test("one day and one week read as one")
    func length() {
        #expect(plan(4, weeks: 6).daysAndWeeks == "4 days a week, 6 weeks")
        #expect(plan(1, weeks: 1).daysAndWeeks == "1 day a week, 1 week")
    }

    @Test("minutes are to the nearest 5, and none without lifts")
    func minutes() throws {
        let minutes = try #require(plan(3, weeks: 6).minutesAWorkout)
        #expect(minutes >= 5 && minutes.isMultiple(of: 5))
        #expect(plan(0, weeks: 6).minutesAWorkout == nil)
    }
}
