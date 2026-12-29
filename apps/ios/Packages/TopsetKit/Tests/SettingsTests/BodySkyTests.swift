import Contracts
import DesignSystem
import Foundation
import Testing

@testable import Settings
@testable import Store
@testable import Training

@Suite("The top of Body")
struct BodySkyTests {
    private let now = DateComponents(calendar: .current, year: 2026, month: 12, day: 26, hour: 9).date ?? .now

    private func trend(_ value: Double, change: Double?) -> BodyTrend {
        BodyTrend(
            latest: BodyEntry(localDate: "2026-12-26", value: value), average7d: value + 1, change4w: change,
            weeks: [])
    }

    private func date(_ month: Int, _ day: Int) -> Date {
        DateComponents(calendar: .current, year: 2026, month: month, day: day, hour: 7).date ?? now
    }

    private func days(_ dates: [Date]) -> [BodyQuery.Day] {
        dates.map {
            BodyQuery.Day(
                localDate: LocalDate.string(for: $0), value: 33.5, measuredAt: $0, isManual: true, externalID: "\($0)")
        }
    }

    @Test("the hand is at this week's average, and the gold starts at the one 4 weeks ago")
    func weight() {
        let sky = BodySky.weight(trend(181, change: -1.5), last: now, now: now)
        #expect(sky.title == "182" && sky.unit == "lb")
        #expect(sky.detail == "Down 1.5 lb over 4 weeks")
        #expect(sky.kit == .scale(.init(now: 182, from: 183.5)))
        #expect(sky.ground == ["7-day average", "Weighed in today"])
    }

    @Test("a first weigh-in has no change yet, and an older one says its day")
    func first() {
        let sky = BodySky.weight(trend(181, change: nil), last: date(12, 6), now: now)
        #expect(sky.detail == nil)
        #expect(sky.ground.last == "Weighed in Dec 6")
        #expect(BodySky.first.kit == .scale(nil))
    }

    @Test("with a goal, the gold starts where they did and the flag is at the goal")
    func goal() {
        let start = date(11, 28)
        let goal = WeightGoal(.lose, startLb: 200, advanced: false, at: start)
        let read = WeightTrailRead(goal, days: [])
        let sky = BodySky.weight(trend(195, change: -4), last: now, goal: read, now: now)
        #expect(sky.kit == .scale(.init(now: 200, from: 200, goal: read.flagLb)))
        #expect(sky.ground.last?.hasPrefix("Goal ") == true)
    }

    @Test("a length is on a tape, body fat on the scale that reads it")
    func measurement() {
        let waist = BodySky.measurement(
            .waistIn, trend: trend(33.5, change: -0.5), days: days([now, date(11, 1), date(9, 12)]), now: now)
        #expect(waist.eyebrow == "Waist")
        #expect(waist.title == "33.5" && waist.unit == "in")
        #expect(waist.kit == .tape(.init(now: 33.5, from: 34)))
        #expect(waist.ground == ["Logged today", "3 times since September"])
        let fat = BodySky.measurement(.bodyFatPct, trend: trend(16, change: nil), days: days([now]), now: now)
        #expect(fat.kit == .scale(.init(now: 16)))
        #expect(fat.ground == ["Logged today"])
    }
}
