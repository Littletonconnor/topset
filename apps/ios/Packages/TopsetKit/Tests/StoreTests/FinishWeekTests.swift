import Foundation
import Testing

@testable import Store

@Suite("The week a finished workout fills")
struct FinishWeekTests {
    @Test("days lifted count once each, and the planned days ahead skip today and days already lifted")
    func counts() {
        let start = Date(timeIntervalSince1970: 1_797_206_400)
        let days = (0..<7).map { index in
            FinishWeek.Day(
                date: start.addingTimeInterval(Double(index) * 86_400), letter: "M", isToday: index == 3,
                lifted: [0, 1, 3].contains(index), planned: [0, 1, 3, 4, 6].contains(index))
        }
        let week = FinishWeek(days: days, planned: 5, deload: false, lifetime: 12)
        #expect(week.lifted == 3)
        #expect(week.plannedAhead.map(\.date) == [days[4].date, days[6].date])
    }
}
