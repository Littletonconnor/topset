import Contracts
import Foundation
import Store
import SwiftData
import Testing

@testable import Settings

@MainActor
@Suite("Health and wearables screen")
struct HealthScreenTests {
    @Test("readings show in their own units")
    func readingText() {
        #expect(HealthScreen.text(.bodyweightLb, value: 182.4) == "182.4 lb")
        #expect(HealthScreen.text(.restingHrBpm, value: 53.6) == "54 bpm")
        #expect(HealthScreen.text(.hrvMs, value: 61) == "61 ms")
        #expect(HealthScreen.text(.sleepMin, value: 440) == "7 h 20 m")
    }

    @Test("a reading row shows only what Health gave, never a typed entry")
    func onlyHealthReadings() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let typed = try #require(BodyLog(context: context).record(.waistIn, value: 33.5))
        let health = BodyMetric(
            MetricRecord(type: .bodyweightLb, value: 182.4, measuredAt: .now, localDate: "2026-12-17"))
        context.insert(health)
        let rows = [typed, health]
        #expect(HealthScreen.latest(.bodyweightLb, in: rows) === health)
        #expect(HealthScreen.latest(.waistIn, in: rows) == nil)
        #expect(HealthScreen.latest(.hrvMs, in: rows) == nil)
    }

    @Test("the page lists every measure Topset asks Health for")
    func everyReadMeasure() {
        #expect(
            HealthScreen.readings.map(\.kind) == [
                .bodyweightLb, .waistIn, .bodyFatPct, .restingHrBpm, .hrvMs, .sleepMin,
            ])
    }
}
