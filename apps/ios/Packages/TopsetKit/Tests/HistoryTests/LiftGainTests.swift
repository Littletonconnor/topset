import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("How far a lift has come, in words")
struct LiftGainTests {
    private let now = CardioSamples.now

    private func trend(_ values: [(String, Double)]) -> LiftTrend {
        var trend = LiftTrend(exerciseID: "back-squat", values: values.map(\.1), best: nil, scale: .short)
        trend.dates = values.map { LocalDate.date(from: $0.0) ?? .distantPast }
        return trend
    }

    @Test("it counts from the end of the month two back, or one back for someone newer")
    func since() {
        let old = LiftGain(trend([("2026-09-01", 100), ("2026-10-28", 200), ("2026-12-21", 222)]), now: now)
        #expect(old?.gained == "22 lb" && old?.words == "since October")
        let newer = LiftGain(trend([("2026-11-10", 200), ("2026-12-21", 222)]), now: now)
        #expect(newer?.words == "since November")
        let new = LiftGain(trend([("2026-12-07", 200), ("2026-12-21", 210)]), now: now)
        #expect(new?.gained == "10 lb" && new?.words == "since Dec 7")
    }

    @Test("level reads as the same, and a drop is said without an arrow")
    func flat() {
        let same = LiftGain(trend([("2026-10-28", 200), ("2026-12-21", 201)]), now: now)
        #expect(same?.gained == nil && same?.words == "Same since October")
        let down = LiftGain(trend([("2026-10-28", 200), ("2026-12-21", 192)]), now: now)
        #expect(down?.gained == nil && down?.words == "8 lb lower since October")
    }

    @Test("nothing to say with one workout, or none for weeks")
    func none() {
        #expect(LiftGain(trend([("2026-12-21", 200)]), now: now) == nil)
        #expect(LiftGain(trend([("2026-10-01", 200), ("2026-11-10", 210)]), now: now) == nil)
    }
}
