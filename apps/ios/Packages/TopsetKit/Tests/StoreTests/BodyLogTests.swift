import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Body log")
struct BodyLogTests {
    let container: ModelContainer
    let body: BodyLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        body = BodyLog(context: container.mainContext)
    }

    private var rows: [BodyMetric] {
        (try? container.mainContext.fetch(FetchDescriptor<BodyMetric>())) ?? []
    }

    private var outbox: [OutboxEntry] {
        (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
    }

    @Test("a typed weigh-in is stored as the lifter's own and queued for the server")
    func recordsAndQueues() throws {
        let row = try #require(body.record(.bodyweightLb, value: 182.4))
        #expect(row.isManual)
        #expect(row.externalID == BodyMetric.manualID(.bodyweightLb, row.localDate))
        #expect(outbox.map(\.kind) == [.putMetrics])
        #expect(body.awaitingHealth().map(\.externalID) == [row.externalID])
    }

    @Test("typing the same day again replaces that day's value")
    func replacesTheDay() {
        body.record(.waistIn, value: 34)
        body.record(.waistIn, value: 33.5)
        #expect(rows.map(\.value) == [33.5])
    }

    @Test("zero, negative and non-numbers are not saved")
    func rejectsNonsense() {
        #expect(body.record(.bodyweightLb, value: 0) == nil)
        #expect(body.record(.bodyweightLb, value: -1) == nil)
        #expect(body.record(.bodyweightLb, value: .nan) == nil)
        #expect(rows.isEmpty)
    }

    @Test("deleting a typed entry marks it deleted and sends that to Health again")
    func deletes() throws {
        let row = try #require(body.record(.bodyweightLb, value: 182.4))
        body.recordHealthSync(row)
        #expect(body.awaitingHealth().isEmpty)
        body.delete(row)
        #expect(row.deletedAt != nil)
        #expect(body.awaitingHealth().count == 1)
    }

    @Test("undoing a delete brings the entry back and sends it to Health again")
    func restores() throws {
        let row = try #require(body.record(.bodyweightLb, value: 182.4))
        body.delete(row)
        body.recordHealthSync(row)
        body.restore(row)
        #expect(row.deletedAt == nil)
        #expect(row.value == 182.4)
        #expect(body.awaitingHealth().map(\.externalID) == [row.externalID])
    }

    @Test("measures Apple Health has no type for never wait for it")
    func healthOnlyForItsTypes() {
        body.record(.chestIn, value: 41)
        #expect(body.awaitingHealth().isEmpty)
    }
}
