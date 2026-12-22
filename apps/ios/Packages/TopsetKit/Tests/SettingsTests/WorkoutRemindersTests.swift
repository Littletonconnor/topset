import Foundation
import Store
import Testing

@testable import Settings

@MainActor
@Suite("Workout reminders")
struct WorkoutRemindersTests {
    @Test("a reminder names the program's day, or just the workout with no program")
    func title() {
        #expect(WorkoutReminders.title(.init(at: .now, day: "Push A")) == "Push A today")
        #expect(WorkoutReminders.title(.init(at: .now, day: nil)) == "Workout today")
    }

    @Test("a picked time round-trips through minutes after midnight")
    func roundTrip() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let date = WorkoutReminders.date(minutes: 7 * 60 + 15, calendar: calendar)
        #expect(WorkoutReminders.minutes(of: date, calendar: calendar) == 435)
    }
}
