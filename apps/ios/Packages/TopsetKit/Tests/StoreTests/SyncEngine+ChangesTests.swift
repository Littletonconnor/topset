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

/// Workouts logged, edited or deleted elsewhere reaching this phone, however old they are.
@MainActor
@Suite("Sync engine: what changed elsewhere")
struct SyncEngineChangesTests {
    /// Answers each read of changes with the next page, and by date with an empty one.
    final class Changes: HTTPTransport {
        private let pages: Mutex<[SessionChangesPage]>
        let queries = Mutex<[String]>([])
        let status: Int

        init(_ pages: [SessionChangesPage], status: Int = 200) {
            self.pages = Mutex(pages)
            self.status = status
        }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            let url = request.url ?? URL(filePath: "/")
            queries.withLock { $0.append("\(url.lastPathComponent)?\(url.query() ?? "")") }
            let body =
                if url.lastPathComponent == "changes" {
                    try WireFormat.encoder().encode(
                        pages.withLock {
                            $0.isEmpty ? SessionChangesPage(sessions: [], deleted: [], marker: "end") : $0.removeFirst()
                        })
                } else {
                    try WireFormat.encoder().encode(SessionPage(sessions: [], earlier: nil, marker: "restored"))
                }
            guard
                let response = HTTPURLResponse(
                    url: url, statusCode: status, httpVersion: nil, headerFields: [RequestReport.header: "1"])
            else { throw APIError.notHTTP }
            return (body, response)
        }
    }

    let container: ModelContainer
    let engine: SyncEngine
    let now = Date.now

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        engine = SyncEngine(modelContainer: container)
    }

    func api(_ changes: Changes) throws -> TopsetAPI {
        TopsetAPI(baseURL: try #require(URL(string: "https://api.example.com")), token: "x", transport: changes)
    }

    /// A finished workout from three months ago, as an AI logs one. Its lifts and sets have ids of their own:
    /// two workouts sharing them would share the lifts too, and either could end up with none.
    func old() throws -> SessionRecord {
        var record = try SyncEngineRestoreTests.fixture()
        record.id = SessionID()
        for lift in record.exercises.indices {
            record.exercises[lift].id = SessionExerciseID()
            for set in record.exercises[lift].sets.indices { record.exercises[lift].sets[set].id = SetID() }
        }
        record.localDate = LocalDate.adding(days: -90, to: LocalDate.string(for: now))
        return record
    }

    var workouts: [Workout] {
        (try? ModelContext(container).fetch(FetchDescriptor<Workout>())) ?? []
    }

    var queued: [OutboxEntry] {
        (try? ModelContext(container).fetch(FetchDescriptor<OutboxEntry>())) ?? []
    }

    /// Reads as often as the pass is due.
    func pull(_ api: TopsetAPI, passes: Int = 1, build: String = "1") async throws {
        for pass in 0..<passes {
            let at = now.addingTimeInterval(Double(pass) * (SyncEngine.changesInterval + 1))
            try await engine.pullChanges(using: api, now: at, build: build)
        }
    }

    @Test("a workout logged for months ago arrives, and the next read goes on from there")
    func arrives() async throws {
        let record = try old()
        let changes = Changes([SessionChangesPage(sessions: [record], deleted: [], marker: "m1")])
        let api = try api(changes)
        try await engine.pullChanges(using: api, now: now)
        #expect(workouts.map(\.id) == [record.id.rawValue])
        #expect(queued.isEmpty)
        #expect(await engine.takePulledLifts().contains("barbell-bench-press"))
        #expect(await engine.takePulledLifts().isEmpty)
        // Not due yet, then due.
        try await engine.pullChanges(using: api, now: now.addingTimeInterval(60))
        #expect(changes.queries.withLock { $0 } == ["changes?"])
        try await engine.pullChanges(using: api, now: now.addingTimeInterval(SyncEngine.changesInterval))
        #expect(changes.queries.withLock { $0 } == ["changes?", "changes?since=m1"])
    }

    @Test("a page with more behind it is followed on the next pass, not five minutes on")
    func followsPages() async throws {
        let (first, second) = (try old(), try old())
        let changes = Changes([
            SessionChangesPage(sessions: [first], deleted: [], marker: "m1", more: true),
            SessionChangesPage(sessions: [second], deleted: [], marker: "m2"),
        ])
        let api = try api(changes)
        for _ in 0..<3 { try await engine.pullChanges(using: api, now: now) }
        #expect(workouts.count == 2)
        #expect(changes.queries.withLock { $0 } == ["changes?", "changes?since=m1"])
    }

    @Test("a workout deleted elsewhere goes, and its lifts' figures are worked out again")
    func takesAway() async throws {
        let (kept, gone) = (try old(), try old())
        let changes = Changes([
            SessionChangesPage(sessions: [kept, gone], deleted: [], marker: "m1"),
            SessionChangesPage(sessions: [], deleted: [gone.id.rawValue, "ses_unknown"], marker: "m2"),
        ])
        let api = try api(changes)
        try await pull(api)
        _ = await engine.takePulledLifts()
        try await engine.pullChanges(using: api, now: now.addingTimeInterval(SyncEngine.changesInterval + 1))
        #expect(workouts.map(\.id) == [kept.id.rawValue])
        #expect(await engine.takePulledLifts().contains("barbell-bench-press"))
        // Taken away here, never asked of the server again.
        #expect(queued.isEmpty)
    }

    @Test("a workout deleted elsewhere stays while it runs here, or while a change made here waits to be sent")
    func keepsWhatChangedHere() async throws {
        let log = WorkoutLog(context: container.mainContext)
        let running = log.start(at: now)
        let edited = try old()
        let changes = Changes([
            SessionChangesPage(sessions: [edited], deleted: [], marker: "m1"),
            SessionChangesPage(sessions: [], deleted: [edited.id.rawValue, running.id], marker: "m2"),
        ])
        let api = try api(changes)
        try await pull(api)
        Outbox.enqueue(.putSession, recordID: edited.id.rawValue, in: container.mainContext, at: now)
        try container.mainContext.save()
        try await engine.pullChanges(using: api, now: now.addingTimeInterval(SyncEngine.changesInterval + 1))
        #expect(Set(workouts.map(\.id)) == [edited.id.rawValue, running.id])
    }

    @Test("a restore says where changes go on from, so signing in doesn't read every workout twice")
    func goesOnFromRestore() async throws {
        let changes = Changes([])
        let api = try api(changes)
        await engine.setRestoring(true)
        try await engine.pullChanges(using: api, now: now)
        #expect(changes.queries.withLock { $0 }.isEmpty)
        _ = try await engine.restorePage(through: "2026-12-17", using: api, now: now)
        try await engine.pullChanges(using: api, now: now)
        #expect(changes.queries.withLock { $0 }.last == "changes?since=restored")
    }

    @Test("a new build reads everything again when the last one couldn't read a workout")
    func startsOverForUnreadable() async throws {
        await engine.keep(SyncEngine.ChangesMark(marker: "m1", unreadIn: "1"))
        let changes = Changes([])
        let api = try api(changes)
        try await pull(api, build: "1")
        #expect(changes.queries.withLock { $0 } == ["changes?since=m1"])
        await engine.forgetLibraryPull()
        try await pull(api, passes: 2, build: "2")
        #expect(changes.queries.withLock { $0 }.suffix(2) == ["changes?", "changes?since=end"])
    }

    @Test("a marker the server refuses is dropped, so the next pass starts over")
    func dropsRefusedMarker() async throws {
        await engine.keep(SyncEngine.ChangesMark(marker: "old"))
        let api = try api(Changes([], status: 400))
        await #expect(throws: APIError.self) { try await engine.pullChanges(using: api, now: now) }
        #expect(await engine.changesMark() == nil)
    }
}
