import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Outbox")
struct OutboxTests {
    @Test("many changes to one workout make one entry")
    func coalesces() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let entries = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(entries.count == 1)
        #expect(entries.first?.kind == .putSession)
    }

    @Test("discarding replaces the upload with a delete")
    func discard() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        log.discard(log.start())
        let entries = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(entries.map(\.kind) == [.deleteSession])
    }

    @Test("retries back off from 5 s to at most an hour")
    func backoff() {
        #expect(Outbox.backoff(attempts: 1) == 5)
        #expect(Outbox.backoff(attempts: 3) == 20)
        #expect(Outbox.backoff(attempts: 30) == 3600)
    }
}
