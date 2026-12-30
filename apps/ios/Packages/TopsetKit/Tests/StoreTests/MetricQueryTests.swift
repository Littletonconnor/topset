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

    @Test("unsent days come oldest first")
    func unsentOldestFirst() throws {
        insert(.hrvMs, 60, on: "2026-12-11")
        insert(.hrvMs, 58, on: "2026-12-09")
        let days = try container.mainContext.fetch(MetricQuery.unsent())
        #expect(days.map(\.localDate) == ["2026-12-09", "2026-12-11"])
    }
}
