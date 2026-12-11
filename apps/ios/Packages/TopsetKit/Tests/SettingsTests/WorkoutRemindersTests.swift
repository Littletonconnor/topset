import Contracts
import Foundation
import Testing

@testable import Settings

@MainActor
@Suite("Workout reminders")
struct WorkoutRemindersTests {
    @Test("Monday is Calendar's 2 and Sunday its 1", arguments: [(Weekday.mon, 2), (.sat, 7), (.sun, 1)])
    func weekday(day: Weekday, expected: Int) {
        let components = WorkoutReminders.components(day, minutes: 18 * 60 + 30)
        #expect(components.weekday == expected)
        #expect(components.hour == 18 && components.minute == 30)
    }

    @Test("a picked time round-trips through minutes after midnight")
    func roundTrip() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let date = WorkoutReminders.date(minutes: 7 * 60 + 15, calendar: calendar)
        #expect(WorkoutReminders.minutes(of: date, calendar: calendar) == 435)
    }
}
