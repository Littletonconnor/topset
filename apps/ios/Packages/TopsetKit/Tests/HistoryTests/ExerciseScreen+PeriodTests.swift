import Foundation
import Testing

@testable import History

@Suite("How far back a lift's page looks")
struct ExerciseScreenPeriodTests {
    private typealias Period = ExerciseScreen.Period
    private let calendar = Calendar.current

    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9)))
    }

    @Test("six months and a year are whole months with this one last, and a month is the last one")
    func starts() throws {
        let now = try date(2026, 12, 28)
        let days = try [date(2026, 11, 28), date(2026, 7, 1), date(2026, 1, 1)].map(calendar.startOfDay)
        #expect([Period.month, .sixMonths, .year].map { $0.start(from: now) } == days)
        #expect(Period.all.start(from: now) == .distantPast)
    }

    @Test("a page opens on a longer range when the kept one has nothing in it")
    func reaching() throws {
        let now = try date(2026, 12, 28)
        let (lately, autumn, old) = (try date(2026, 12, 20), try date(2026, 9, 20), try date(2024, 9, 20))
        #expect(Period.month.reaching(lately, now: now) == .month)
        #expect(Period.month.reaching(autumn, now: now) == .sixMonths)
        #expect(Period.sixMonths.reaching(old, now: now) == .all)
        #expect(Period.all.reaching(lately, now: now) == .all, "never a shorter one than asked for")
        #expect(Period.year.reaching(nil, now: now) == .year)
    }
}
