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

/// Topset can't be reached for a while, with ten workouts waiting.
@MainActor
@Suite("Sync engine: an outage")
struct SyncEngineOutageTests {
    /// Unreachable while `isDown`, and always for a path ending in `lost`; takes everything else.
    private final class Server: HTTPTransport {
        let isDown = Mutex(true)
        let asked = Mutex(0)
        let lost: String?

        init(lost: String? = nil) { self.lost = lost }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            asked.withLock { $0 += 1 }
            let url = request.url ?? URL(filePath: "/")
            if isDown.withLock({ $0 }) || url.lastPathComponent == lost { throw URLError(.timedOut) }
            let status = request.httpMethod == "PUT" ? 204 : 500
            let headers = [RequestReport.header: "1"]
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)
            guard let response else { throw APIError.notHTTP }
            return (Data(), response)
        }
    }

    let container: ModelContainer
    let engine: SyncEngine
    let workouts: [String]

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        engine = SyncEngine(modelContainer: container)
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

    private func drain(_ server: Server, at now: Date) async -> SyncEngine.Outcome {
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: server)
        return await engine.drain(using: api, athleteID: AthleteID(), now: now)
    }

    private func entries() throws -> [OutboxEntry] {
        try ModelContext(container).fetch(FetchDescriptor<OutboxEntry>())
    }

    @Test("a server that is down is asked twice, not once for every change, and nothing is lost")
    func stopsAsking() async throws {
        let server = Server()
        let now = Date.now
        #expect(await drain(server, at: now) == .sent(count: 0, remaining: 10))
        #expect(server.asked.withLock { $0 } == 2 * SyncEngine.workoutsAtOnce)
        #expect(try entries().allSatisfy { $0.failure == .offline && $0.notBefore > now })
    }

    @Test("after hours down, everything goes up within a minute of it coming back")
    func recovers() async throws {
        let server = Server()
        var now = Date.now
        for _ in 0..<200 {
            _ = await drain(server, at: now)
            let next = try #require(await engine.waiting().nextAttempt)
            #expect(next.timeIntervalSince(now) <= 60)
            now = next
        }
        server.isDown.withLock { $0 = false }
        #expect(await drain(server, at: now) == .sent(count: 10, remaining: 0))
    }

    @Test("one change that never gets through holds back none of the others")
    func oneLost() async throws {
        // First in line, ahead of every workout.
        let gym = GymID().rawValue
        Outbox.enqueue(.deleteGym, recordID: gym, in: container.mainContext)
        try container.mainContext.save()
        let server = Server(lost: gym)
        server.isDown.withLock { $0 = false }
        #expect(await drain(server, at: .now) == .sent(count: 10, remaining: 1))
        #expect(try entries().map(\.recordID) == [gym])
    }

    @Test("back online, what waited is due at once, and what was refused keeps its day")
    func dueOnReturn() async throws {
        let now = Date.now
        _ = await drain(Server(), at: now)
        let context = ModelContext(container)
        let refused = try #require(try context.fetch(FetchDescriptor<OutboxEntry>()).first)
        refused.lastError = OutboxEntry.Failure.refused.rawValue
        refused.notBefore = now.addingTimeInterval(86_400)
        try context.save()
        await engine.makeUnsentDue(now: now)
        #expect(try entries().filter { $0.notBefore > now }.map(\.key) == [refused.key])
    }
}
