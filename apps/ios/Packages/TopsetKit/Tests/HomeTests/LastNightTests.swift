import Contracts
import Foundation
import Testing

@testable import Home

@Suite("Last night")
struct LastNightTests {
    /// `count` nights of sleep and HRV before 2026-12-16, at the same values.
    private func history(_ count: Int, sleep: Double = 420, hrv: Double = 60)
        -> [(kind: MetricKind, value: Double, localDate: String)]
    {
        (0..<count).flatMap { day in
            let date = String(format: "2026-11-%02d", day + 1)
            return [(MetricKind.sleepMin, sleep, date), (MetricKind.hrvMs, hrv, date)]
        }
    }

    @Test("nothing from Health means no section at all")
    func none() {
        #expect(LastNight([], today: "2026-12-16") == nil)
    }

    @Test("with 14 nights, sleep and HRV compare with the usual")
    func compares() throws {
        let days = history(14) + [(.sleepMin, 460, "2026-12-16"), (.hrvMs, 61, "2026-12-16")]
        let night = try #require(LastNight(days, today: "2026-12-16"))
        #expect(night.sleep?.note == "40 min over your usual")
        #expect(night.hrv?.note == "Within your normal")
        #expect(night.learningNights == nil)
    }

    @Test("before 14 nights it says it is still learning, and how far along")
    func learning() throws {
        let days = history(6) + [(.sleepMin, 460, "2026-12-16")]
        let night = try #require(LastNight(days, today: "2026-12-16"))
        #expect(night.sleep?.note == "Learning your usual")
        #expect(night.hrv == nil)
        #expect(night.learningNights == 6)
    }

    @Test("history but nothing from last night shows the section with no facts")
    func noLastNight() throws {
        let night = try #require(LastNight(history(20), today: "2026-12-16"))
        #expect(night.sleep == nil)
        #expect(night.hrv == nil)
    }

    @Test("sleep notes round to the minute and name hours past an hour")
    func sleepNotes() {
        #expect(LastNight.sleepNote(430, usual: 420) == "About your usual")
        #expect(LastNight.sleepNote(330, usual: 420) == "1 h 30 m under your usual")
        #expect(LastNight.sleepText(460) == "7 h 40 m")
    }

    @Test("HRV more than 10% off the usual is named")
    func hrvNotes() {
        #expect(LastNight.hrvNote(50, usual: 60) == "Below your normal")
        #expect(LastNight.hrvNote(70, usual: 60) == "Above your normal")
    }
}
