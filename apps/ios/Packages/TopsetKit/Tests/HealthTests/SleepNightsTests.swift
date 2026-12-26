import Foundation
import Testing

@testable import Health

@Suite("Sleep nights")
struct SleepNightsTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago") ?? .gmt
        return calendar
    }()

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        let parts = DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)
        return calendar.date(from: parts) ?? .distantPast
    }

    @Test("a night counts toward the day you wake up")
    func wakeDay() {
        let night = DateInterval(start: at(10, 23), end: at(11, 6, 30))
        #expect(SleepNights.minutes(asleep: [night], calendar: calendar) == ["2026-12-11": 450])
    }

    @Test("a night begins with its first sleep, whichever device saw it")
    func starts() {
        let watch = DateInterval(start: at(10, 23, 20), end: at(11, 6))
        let phone = DateInterval(start: at(11, 0), end: at(11, 7))
        #expect(
            SleepNights.starts(asleep: [phone, watch], calendar: calendar) == ["2026-12-11": at(10, 23, 20)])
    }

    @Test("the Watch and the phone recording the same night count it once")
    func overlap() {
        let watch = DateInterval(start: at(10, 23), end: at(11, 6))
        let phone = DateInterval(start: at(11, 0), end: at(11, 7))
        #expect(SleepNights.minutes(asleep: [watch, phone], calendar: calendar) == ["2026-12-11": 480])
    }

    @Test("asleep before midnight and after joins one night; an evening nap counts toward tomorrow")
    func splitNight() {
        let early = DateInterval(start: at(10, 22), end: at(10, 23, 30))
        let late = DateInterval(start: at(11, 0), end: at(11, 6))
        #expect(SleepNights.minutes(asleep: [early, late], calendar: calendar) == ["2026-12-11": 450])
    }
}
