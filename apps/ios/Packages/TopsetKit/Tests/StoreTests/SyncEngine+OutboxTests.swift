import APIClient
import Contracts
import Foundation
import SwiftData
import Synchronization
import Testing

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Takes every workout but the ones it refuses, and remembers how many were on
/// their way at once.
private final class CountingServer: HTTPTransport {
    private struct Seen {
        var waiting = 0
        var most = 0
        var taken = 0
    }

    private let seen = Mutex(Seen())
    /// What a workout's save is answered with, by its id; 204 when not here.
    private let statuses: [String: Int]

    init(statuses: [String: Int] = [:]) { self.statuses = statuses }

    var most: Int { seen.withLock { $0.most } }
    var taken: Int { seen.withLock { $0.taken } }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        var status = 500
        if request.httpMethod == "PUT" {
            seen.withLock { seen in
                seen.waiting += 1
                seen.most = max(seen.most, seen.waiting)
            }
            try await Task.sleep(for: .milliseconds(20))
            status = statuses[url.lastPathComponent] ?? 204
            seen.withLock { seen in
                seen.waiting -= 1
                seen.taken += status == 204 ? 1 : 0
            }
        }
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
        guard let response else { throw APIError.notHTTP }
        return (Data(), response)
    }
}

@MainActor
@Suite("Sync engine, a history going up")
struct SyncEngineOutboxTests {
    let container: ModelContainer
    /// Ten finished workouts waiting to go up, oldest first.
    let workouts: [String]

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        workouts = (0..<10).map { index in
            let workout = Workout(name: "Push", startedAt: .now.addingTimeInterval(Double(index - 20) * 86_400))
            workout.status = .completed
            workout.endedAt = workout.startedAt.addingTimeInterval(3_600)
            context.insert(workout)
            Outbox.enqueue(.putSession, recordID: workout.id, in: context, at: workout.startedAt)
            return workout.id
        }
        try context.save()
    }

    private func drain(_ server: CountingServer) async -> SyncEngine.Outcome {
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: server)
        return await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())
    }

    private func entries() throws -> [OutboxEntry] {
        try ModelContext(container).fetch(FetchDescriptor<OutboxEntry>())
    }

    @Test("workouts go up four at a time, and every one leaves the outbox")
    func together() async throws {
        let server = CountingServer()
        #expect(await drain(server) == .sent(count: 10, remaining: 0))
        #expect(server.most == SyncEngine.workoutsAtOnce)
        #expect(try entries().isEmpty)
    }

    @Test("one the server refuses waits alone, and the others beside it still go")
    func refused() async throws {
        let server = CountingServer(statuses: [workouts[1]: 422])
        #expect(await drain(server) == .sent(count: 9, remaining: 1))
        let left = try #require(try entries().first)
        #expect(left.recordID == workouts[1])
        #expect(left.lastError == OutboxEntry.Failure.refused.rawValue)
        #expect(left.attempts == 1)
    }

    @Test("a sign-in that ran out stops the pass, and what was already taken is not sent again")
    func signedOut() async throws {
        let server = CountingServer(statuses: [workouts[5]: 401])
        #expect(await drain(server) == .needsSignIn)
        #expect(server.taken == 7)
        #expect(try entries().count == 3)
        #expect(try entries().allSatisfy { $0.attempts == 0 })
    }

    @Test("only workouts share a trip; everything else keeps its place in line")
    func batches() {
        let kinds: [OutboxEntry.Kind] = [.putProfile, .putSession, .putSession, .putMetrics, .putSession]
        let due = kinds.enumerated().map { OutboxEntry(kind: $1, recordID: "\($0)") }
        #expect(SyncEngine.batches(of: due).map(\.count) == [1, 2, 1, 1])
    }
}
