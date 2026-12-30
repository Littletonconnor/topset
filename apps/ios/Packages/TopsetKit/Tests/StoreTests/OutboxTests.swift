import APIClient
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

    @Test("a failure is filed by what happens next")
    func failures() {
        #expect(Outbox.failure(for: URLError(.notConnectedToInternet)) == .offline)
        #expect(Outbox.failure(for: APIError.unavailable(status: nil)) == .offline)
        #expect(Outbox.failure(for: APIError.unavailable(status: 503)) == .busy)
        #expect(Outbox.failure(for: APIError.rejected(status: 422, message: nil)) == .refused)
        #expect(Outbox.isCancellation(URLError(.cancelled)))
        #expect(Outbox.isCancellation(CancellationError()))
        #expect(!Outbox.isCancellation(URLError(.timedOut)))
    }

    @Test("retries back off from 5 s, to a minute while Topset can't be reached and to 5 after a fault")
    func backoff() {
        #expect(Outbox.backoff(attempts: 1, after: .offline) == 5)
        #expect(Outbox.backoff(attempts: 3, after: .busy) == 20)
        #expect(Outbox.backoff(attempts: 30, after: .offline) == 60)
        #expect(Outbox.backoff(attempts: 30, after: .busy) == 300)
    }
}
