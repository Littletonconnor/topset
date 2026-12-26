import Foundation
import Testing

@testable import Store

@Suite("Bedtime")
struct BedtimeTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago") ?? .gmt
        return calendar
    }()

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    @Test("asleep around midnight and an hour short: in bed an hour earlier, up at the same time")
    func earlier() throws {
        let nights = [
            Bedtime.Night(asleep: at(10, 23, 50), woke: at(11, 6, 25)),
            Bedtime.Night(asleep: at(12, 0, 5), woke: at(12, 6, 30)),
            Bedtime.Night(asleep: at(13, 0, 20), woke: at(13, 6, 40)),
        ]
        let bedtime = try #require(Bedtime(nights, short: 62, calendar: calendar))
        #expect(bedtime == Bedtime(bed: 23 * 60, wake: 6 * 60 + 30, earlier: 60))
        #expect(bedtime.reminder == 22 * 60 + 30)
    }

    @Test("a small gap still moves half an hour, and a huge one no more than two", arguments: [(10.0, 30), (200, 120)])
    func bounds(short: Double, earlier: Int) throws {
        let night = Bedtime.Night(asleep: at(10, 23), woke: at(11, 6))
        #expect(try #require(Bedtime([night], short: short, calendar: calendar)).earlier == earlier)
    }

    @Test("no nights, no bedtime")
    func none() { #expect(Bedtime([], short: 60) == nil) }

    @Test("seven reminders, tonight's too unless its time has passed")
    func reminders() {
        let bedtime = Bedtime(bed: 15, wake: 420, earlier: 60)
        #expect(bedtime.reminder == 23 * 60 + 45)
        let evening = bedtime.reminders(from: at(14, 9), calendar: calendar)
        #expect(evening.count == 7)
        #expect(evening.first == at(14, 23, 45))
        #expect(bedtime.reminders(from: at(14, 23, 50), calendar: calendar).first == at(15, 23, 45))
    }

    @Test("when the lifter fell asleep is kept for six weeks, the newest read winning")
    func starts() throws {
        let defaults = try #require(UserDefaults(suiteName: "sleep-\(UUID().uuidString)"))
        SleepStarts.keep(["2026-10-01": at(1, 23), "2026-12-10": at(9, 23)], defaults: defaults)
        SleepStarts.keep(["2026-12-10": at(9, 22), "2026-12-11": at(10, 23)], defaults: defaults)
        #expect(SleepStarts.read(defaults) == ["2026-12-10": at(9, 22), "2026-12-11": at(10, 23)])
    }
}
