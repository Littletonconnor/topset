import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Metric query")
struct MetricQueryTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private func insert(_ kind: MetricKind, _ value: Double, on day: String) {
        let record = MetricRecord(type: kind, value: value, measuredAt: .now, localDate: day)
        container.mainContext.insert(BodyMetric(record, at: .now))
    }

    private func calendar() throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        return calendar
    }

    @Test("readiness reads the last 31 days of HRV, resting heart rate and sleep only")
    func readsTheReadinessWindow() throws {
        let calendar = try calendar()
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 8)))
        insert(.hrvMs, 60, on: "2026-12-11")
        insert(.sleepMin, 420, on: "2026-11-11")
        insert(.restingHrBpm, 52, on: "2026-11-10")
        insert(.bodyweightLb, 182, on: "2026-12-11")
        let days = try container.mainContext.fetch(MetricQuery.readinessDays(endingOn: now, calendar: calendar))
        #expect(Set(days.map(\.externalID)) == ["hrv_ms:2026-12-11", "sleep_min:2026-11-11"])
    }

    @Test("no days means no readiness")
    func nothingWithoutDays() throws {
        #expect(MetricQuery.readiness(from: [], on: .now, calendar: try calendar()) == nil)
    }

    @Test("readiness from a full window takes well under a frame")
    func readinessIsFast() throws {
        let calendar = try calendar()
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 8)))
        for offset in 0...30 {
            let day = LocalDate.string(for: now.addingTimeInterval(-Double(offset) * 86_400), calendar: calendar)
            insert(.hrvMs, 55 + Double(offset % 7), on: day)
            insert(.restingHrBpm, 52 + Double(offset % 3), on: day)
            insert(.sleepMin, 400 + Double(offset % 5) * 10, on: day)
        }
        let days = try container.mainContext.fetch(MetricQuery.readinessDays(endingOn: now, calendar: calendar))
        #expect(days.count == 93)
        let clock = ContinuousClock()
        let times = (0..<50).map { _ in
            clock.measure { _ = MetricQuery.readiness(from: days, on: now, calendar: calendar) }
        }
        // Home's main-thread budget per change is 8 ms; this keeps a wide margin. The fastest run: the shared
        // runner pausing the test or running other tests beside it only adds to a run.
        #expect(try #require(times.min()) < .milliseconds(4))
    }

    @Test("unsent days come oldest first")
    func unsentOldestFirst() throws {
        insert(.hrvMs, 60, on: "2026-12-11")
        insert(.hrvMs, 58, on: "2026-12-09")
        let days = try container.mainContext.fetch(MetricQuery.unsent())
        #expect(days.map(\.localDate) == ["2026-12-09", "2026-12-11"])
    }
}
