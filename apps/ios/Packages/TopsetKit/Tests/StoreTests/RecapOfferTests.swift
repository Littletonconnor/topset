import Foundation
import Testing

@testable import Store

@Suite("Recap offers")
struct RecapOfferTests {
    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        DateComponents(calendar: .iso, year: year, month: month, day: day).date ?? .distantPast
    }

    @Test("last month is offered from the 1st to the 7th, when it had a workout")
    func month() {
        let trained: Set = ["2026-10-30", "2026-11-03", "2026-11-05", "2026-12-01"]
        let offers = RecapOffer.offers(now: date(2026, 12, 7), trainedOn: trained)
        #expect(offers == [RecapOffer(period: .month(date(2026, 11, 1)), days: 2)])
        #expect(RecapOffer.offers(now: date(2026, 12, 8), trainedOn: trained).isEmpty)
        #expect(RecapOffer.offers(now: date(2026, 12, 1), trainedOn: ["2026-10-30"]).isEmpty)
    }

    @Test("January offers the year before December, once two of its months have workouts")
    func year() {
        let offers = RecapOffer.offers(now: date(2027, 1, 1), trainedOn: ["2026-03-02", "2026-12-04"])
        #expect(offers.map { $0.period.key() } == ["2026", "2026-12"])
        #expect(offers.map(\.days) == [2, 1])
        let december = RecapOffer.offers(now: date(2027, 1, 1), trainedOn: ["2026-12-02", "2026-12-04"])
        #expect(december.map { $0.period.key() } == ["2026-12"])
        #expect(RecapOffer.readsFrom(now: date(2027, 1, 1)) == date(2026, 1, 1))
        #expect(RecapOffer.readsFrom(now: date(2027, 1, 8)) == nil)
    }

    @Test("opening one recap leaves the others waiting")
    func opened() throws {
        let defaults = try #require(UserDefaults(suiteName: "RecapOfferTests"))
        defaults.removePersistentDomain(forName: "RecapOfferTests")
        let year = RecapOffer(period: .year(date(2026, 1, 1)), days: 2)
        let month = RecapOffer(period: .month(date(2026, 12, 1)), days: 1)
        RecapOffer.markOpened(year.period, defaults: defaults)
        RecapOffer.markOpened(year.period, defaults: defaults)
        let opened = defaults.string(forKey: RecapOffer.openedKey) ?? ""
        #expect(opened == "2026")
        #expect(year.isOpened(in: opened))
        #expect(!month.isOpened(in: opened))
    }
}
