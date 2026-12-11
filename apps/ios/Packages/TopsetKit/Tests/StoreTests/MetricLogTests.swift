import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Metric log")
struct MetricLogTests {
    let container: ModelContainer
    let metrics: MetricLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        metrics = MetricLog(modelContainer: container)
    }

    private func hrv(_ value: Double, on day: String) -> MetricRecord {
        MetricRecord(type: .hrvMs, value: value, measuredAt: .now, localDate: day)
    }

    private var rows: [BodyMetric] {
        (try? container.mainContext.fetch(FetchDescriptor<BodyMetric>())) ?? []
    }

    private var outbox: [OutboxEntry] {
        (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
    }

    @Test("new days are stored and queued once")
    func storesNewDays() async {
        let changed = await metrics.record([hrv(62, on: "2026-12-10"), hrv(58, on: "2026-12-11")])
        #expect(changed == 2)
        #expect(rows.count == 2)
        #expect(outbox.map(\.kind) == [.putMetrics])
    }

    @Test("a day read again with the same value changes nothing")
    func ignoresRepeats() async {
        await metrics.record([hrv(62, on: "2026-12-10")])
        #expect(await metrics.record([hrv(62, on: "2026-12-10")]) == 0)
        #expect(rows.count == 1)
    }

    @Test("a changed value replaces the day and waits to be sent again")
    func replacesChangedDays() async throws {
        await metrics.record([hrv(62, on: "2026-12-10")])
        let row = try #require(rows.first)
        row.sentAt = .now
        try container.mainContext.save()
        #expect(await metrics.record([hrv(70, on: "2026-12-10")]) == 1)
        let updated = try #require(rows.first)
        #expect(updated.value == 70)
        #expect(updated.sentAt == nil)
    }

    @Test("values Health should never give are skipped")
    func skipsInvalidValues() async {
        #expect(await metrics.record([hrv(-1, on: "2026-12-10"), hrv(.nan, on: "2026-12-11")]) == 0)
        #expect(rows.isEmpty)
        #expect(outbox.isEmpty)
    }
}
