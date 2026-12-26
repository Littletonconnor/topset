import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Body query")
struct BodyQueryTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private func health(_ kind: MetricKind, _ value: Double, on day: String, at time: TimeInterval) -> BodyMetric {
        let row = BodyMetric(
            MetricRecord(type: kind, value: value, measuredAt: Date(timeIntervalSince1970: time), localDate: day),
            at: .now)
        container.mainContext.insert(row)
        return row
    }

    private var rows: [BodyMetric] {
        (try? container.mainContext.fetch(BodyQuery.entries())) ?? []
    }

    @Test("one value a day, the later reading winning, newest day first")
    func oneADay() {
        _ = health(.bodyweightLb, 183, on: "2026-12-13", at: 1_000)
        _ = health(.bodyweightLb, 182, on: "2026-12-14", at: 2_000)
        _ = health(.bodyweightLb, 181.6, on: "2026-12-14", at: 3_000)
        let days = BodyQuery.days(.bodyweightLb, in: rows)
        #expect(days.map(\.localDate) == ["2026-12-14", "2026-12-13"])
        #expect(days.first?.value == 181.6)
    }

    @Test("the latest of one measure is the newest day's later reading, as the days list says")
    func latest() throws {
        let context = container.mainContext
        #expect(try context.fetch(BodyQuery.latest(.bodyweightLb)).isEmpty)
        _ = health(.bodyweightLb, 183, on: "2026-12-13", at: 4_000)
        _ = health(.bodyweightLb, 182, on: "2026-12-14", at: 2_000)
        _ = health(.bodyweightLb, 181.6, on: "2026-12-14", at: 3_000)
        _ = health(.waistIn, 34, on: "2026-12-15", at: 5_000)
        let deleted = health(.bodyweightLb, 150, on: "2026-12-16", at: 6_000)
        deleted.deletedAt = .now
        #expect(try context.fetch(BodyQuery.latest(.bodyweightLb)).map(\.value) == [181.6])
        #expect(BodyQuery.days(.bodyweightLb, in: rows).first?.value == 181.6)
        #expect(try context.fetch(BodyQuery.latest(.waistIn)).map(\.value) == [34])
    }

    @Test("a deleted entry never shows and never feeds calibration")
    func skipsDeleted() {
        _ = health(.bodyweightLb, 183, on: "2026-12-13", at: 1_000)
        let deleted = health(.bodyweightLb, 150, on: "2026-12-14", at: 2_000)
        deleted.deletedAt = .now
        #expect(BodyQuery.days(.bodyweightLb, in: rows).map(\.value) == [183])
        #expect(BodyQuery.latestBodyweight(in: container.mainContext) == 183)
    }

    @Test("logged lists measures in the Body screen's order")
    func loggedOrder() {
        _ = health(.waistIn, 34, on: "2026-12-14", at: 1_000)
        _ = health(.bodyweightLb, 182, on: "2026-12-14", at: 1_000)
        #expect(BodyQuery.logged(in: rows) == [.bodyweightLb, .waistIn])
    }
}
