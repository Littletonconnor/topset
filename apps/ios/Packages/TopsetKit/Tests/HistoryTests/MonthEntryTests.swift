import Foundation
import Testing

@testable import History
@testable import Store

@Suite("A month's list")
struct MonthEntryTests {
    private func day(_ day: Int) -> Date {
        DateComponents(calendar: .current, year: 2026, month: 12, day: day).date ?? .now
    }

    @Test("workouts and changed days share one list, newest first")
    func order() {
        let workout = { (number: Int) in
            TrainedMonth.Row(
                id: "w\(number)", key: "", date: day(number), name: "Upper", exerciseID: "deadlift", lead: "",
                isBest: false)
        }
        let rest = OffDays.Row(id: "o18", date: day(18), name: "Upper B", summary: "Rest day", reason: nil)
        #expect(MonthEntry.list([workout(22), workout(15)], [rest]).map(\.id) == ["w22", "o18", "w15"])
    }

    @Test("a day with several workouts names each, with its time only when two share a name")
    func choice() {
        #expect(MonthEntry.choice("Workout C", at: day(27), among: ["Workout C", "Treadmill Walk"]) == "Workout C")
        #expect(MonthEntry.choice("Squat", at: day(27), among: ["Squat", "Squat"]).hasPrefix("Squat, "))
    }
}
