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

/// Past workouts coming back from the account onto an empty phone.
@MainActor
@Suite("Sync engine: restoring history")
struct SyncEngineRestoreTests {
    /// Answers GET /v1/sessions with one page and keeps each query.
    final class Pages: HTTPTransport {
        let body: Data
        let queries = Mutex<[String]>([])

        init(body: Data) {
            self.body = body
        }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            let url = request.url ?? URL(filePath: "/")
            queries.withLock { $0.append(url.query() ?? "") }
            guard let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            else { throw APIError.notHTTP }
            return (body, response)
        }
    }

    static func fixture() throws -> SessionRecord {
        let root = URL(filePath: #filePath).resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let data = try Data(
            contentsOf: root.appending(path: "packages/schema/fixtures/valid/Session/push-a-week-3.json"))
        return try WireFormat.decoder().decode(SessionRecord.self, from: data)
    }

    let container: ModelContainer
    let engine: SyncEngine

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        engine = SyncEngine(modelContainer: container)
    }

    func api(earlier: String?, sessions: [SessionRecord]? = nil) throws -> (TopsetAPI, Pages) {
        let page = SessionPage(sessions: try sessions ?? [Self.fixture()], earlier: earlier)
        let transport = Pages(body: try WireFormat.encoder().encode(page))
        let base = try #require(URL(string: "https://api.example.com"))
        return (TopsetAPI(baseURL: base, token: "x", transport: transport), transport)
    }

    var workouts: [Workout] {
        (try? container.mainContext.fetch(FetchDescriptor<Workout>())) ?? []
    }

    @Test("writes a finished workout under the server's ids with every logged set, and nothing to send")
    func restoresWorkout() async throws {
        let record = try Self.fixture()
        let (api, transport) = try api(earlier: "2026-09-01")
        let page = try await engine.restorePage(through: "2026-12-17", using: api)
        #expect(page.restored == 1)
        #expect(page.earlier == "2026-09-01")
        #expect(page.touched.contains("barbell-bench-press"))
        #expect(transport.queries.withLock { $0 } == ["from=2026-09-18&to=2026-12-17"])
        let workout = try #require(workouts.first)
        #expect(workout.id == record.id.rawValue)
        #expect(workout.status == .completed)
        #expect(workout.localDate == record.localDate)
        let sets = workout.orderedExercises.flatMap(\.orderedSets)
        let sent = record.exercises.flatMap(\.sets).count
        let allLogged = sets.allSatisfy(\.isLogged)
        #expect(sets.count == sent)
        #expect(allLogged)
        #expect(workout.orderedExercises.first?.exerciseID == "barbell-bench-press")
        #expect(try container.mainContext.fetch(FetchDescriptor<OutboxEntry>()).isEmpty)
    }

    @Test("a workout already on the phone, or deleted here and not yet sent, isn't written again")
    func skipsKnown() async throws {
        let (api, _) = try api(earlier: nil)
        _ = try await engine.restorePage(through: "2026-12-17", using: api)
        let again = try await engine.restorePage(through: "2026-12-17", using: api)
        #expect(again.restored == 0)
        #expect(workouts.count == 1)

        let fresh = try TopsetStore.makeContainer(inMemory: true)
        Outbox.enqueue(.deleteSession, recordID: try Self.fixture().id.rawValue, in: fresh.mainContext)
        try fresh.mainContext.save()
        let deleted = try await SyncEngine(modelContainer: fresh).restorePage(through: "2026-12-17", using: api)
        #expect(deleted.restored == 0)
    }

    @Test("moves a local date by whole days across months and years")
    func addsDays() {
        #expect(LocalDate.adding(days: -90, to: "2026-12-17") == "2026-09-18")
        #expect(LocalDate.adding(days: 1, to: "2026-12-31") == "2027-01-01")
        #expect(LocalDate.adding(days: 1, to: "not a date") == "not a date")
    }

    /// The fixture as a workout still running on the account, started `ago` before `now`.
    static func running(startedAgo ago: TimeInterval, now: Date) throws -> SessionRecord {
        var record = try fixture()
        record.status = .inProgress
        record.startedAt = now.addingTimeInterval(-ago)
        record.endedAt = nil
        return record
    }

    var queued: [OutboxEntry] {
        (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
    }

    @Test("a workout the phone died in the middle of comes back running, every set in it, to resume")
    func resumesRunning() async throws {
        let now = Date.now
        let record = try Self.running(startedAgo: 1800, now: now)
        let (api, _) = try api(earlier: nil, sessions: [record])
        let page = try await engine.restorePage(through: "2026-12-17", using: api, now: now)
        #expect(page.restored == 1)
        let workout = try #require(WorkoutLog(context: container.mainContext).activeWorkout())
        #expect(workout.id == record.id.rawValue)
        #expect(workout.endedAt == nil)
        #expect(workout.orderedExercises.flatMap(\.orderedSets).count == record.exercises.flatMap(\.sets).count)
        #expect(queued.isEmpty)
    }

    @Test("an old workout left running on the account comes back finished, and the account hears so")
    func finishesStale() async throws {
        let now = Date.now
        let record = try Self.running(startedAgo: 3 * 86_400, now: now)
        let (api, _) = try api(earlier: nil, sessions: [record])
        _ = try await engine.restorePage(through: "2026-12-17", using: api, now: now)
        #expect(WorkoutLog(context: container.mainContext).activeWorkout() == nil)
        let workout = try #require(workouts.first)
        #expect(workout.status == .completed)
        #expect(workout.endedAt != nil)
        #expect(queued.map(\.key) == ["put_session:\(record.id.rawValue)"])
    }

    @Test("a running workout on the account never replaces the one running here; it comes back finished")
    func keepsLocalRunning() async throws {
        let now = Date.now
        let local = WorkoutLog(context: container.mainContext).start(at: now)
        try container.mainContext.save()
        let record = try Self.running(startedAgo: 600, now: now)
        let (api, _) = try api(earlier: nil, sessions: [record])
        _ = try await engine.restorePage(through: "2026-12-17", using: api, now: now)
        #expect(WorkoutLog(context: container.mainContext).activeWorkout()?.id == local.id)
        let restored = try #require(workouts.first { $0.id == record.id.rawValue })
        #expect(restored.status == .completed)
    }

    @Test("a workout finished on another phone or logged by an AI arrives, and is read at most every 15 minutes")
    func pullsRecent() async throws {
        let now = Date.now
        var other = try Self.fixture()
        other.id = SessionID()
        let running = try Self.running(startedAgo: 600, now: now)
        let (api, transport) = try api(earlier: nil, sessions: [other, running])
        try await engine.pullRecent(using: api, now: now)
        // Only the finished one: one still running elsewhere arrives once it is done.
        #expect(workouts.map(\.id) == [other.id.rawValue])
        #expect(queued.isEmpty)
        #expect(await engine.takePulledLifts().contains("barbell-bench-press"))
        #expect(await engine.takePulledLifts().isEmpty)
        try await engine.pullRecent(using: api, now: now.addingTimeInterval(60))
        #expect(transport.queries.withLock { $0 }.count == 1)
        try await engine.pullRecent(using: api, now: now.addingTimeInterval(16 * 60))
        #expect(transport.queries.withLock { $0 }.count == 2)
        #expect(workouts.count == 1)
    }
}
