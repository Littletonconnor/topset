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

    func api(earlier: String?) throws -> (TopsetAPI, Pages) {
        let page = SessionPage(sessions: [try Self.fixture()], earlier: earlier)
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
}
