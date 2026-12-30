import APIClient
import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Answers every request with 204, after running `during` as if the lifter
/// kept tapping while the request was out.
private struct SlowTransport: HTTPTransport {
    let during: @Sendable () async -> Void

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        await during()
        let url = request.url ?? URL(filePath: "/")
        let response = HTTPURLResponse(
            url: url, statusCode: 204, httpVersion: nil, headerFields: [RequestReport.header: "1"])
        guard let response else { throw APIError.notHTTP }
        return (Data(), response)
    }
}

/// Answers GET /v1/proposals with `proposals` and fails every other read.
private struct DraftsOnlyTransport: HTTPTransport {
    let proposals: String

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        let drafts = url.lastPathComponent == "proposals"
        let response = HTTPURLResponse(
            url: url, statusCode: drafts ? 200 : 500, httpVersion: nil, headerFields: [RequestReport.header: "1"])
        guard let response else { throw APIError.notHTTP }
        return (Data((drafts ? proposals : "").utf8), response)
    }
}

/// Fails every request with `error`.
private struct FailingTransport: HTTPTransport {
    let error: any Error & Sendable

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        throw error
    }
}

@MainActor
@Suite("Sync engine")
struct SyncEngineTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func api(during: @escaping @Sendable () async -> Void = {}) -> TopsetAPI {
        TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: SlowTransport(during: during))
    }

    private var entries: Int {
        (try? container.mainContext.fetchCount(FetchDescriptor<OutboxEntry>())) ?? -1
    }

    @Test("an accepted change leaves the outbox")
    func sends() async throws {
        _ = log.start(at: .now.addingTimeInterval(-60))
        let engine = SyncEngine(modelContainer: container)
        let outcome = await engine.drain(using: api(), athleteID: AthleteID())
        #expect(outcome == .sent(count: 1, remaining: 0))
        #expect(entries == 0)
    }

    @Test("a cheer an older version left waiting is let go, and nothing is sent")
    func leftoverCheer() async throws {
        let entry = OutboxEntry(kind: .putFriendSharing, recordID: "ath_alex:ses_1")
        entry.kindRaw = "cheer_workout"
        container.mainContext.insert(entry)
        try container.mainContext.save()
        // Refuses whatever is sent, so an entry that went up would still be waiting.
        let transport = FailingTransport(error: APIError.rejected(status: 422, message: nil))
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: transport)
        _ = await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())
        #expect(entries == 0)
    }

    @Test("a change made while the request is out is kept and sent next")
    func editDuringSend() async throws {
        let workout = log.start(at: .now.addingTimeInterval(-60))
        let id = workout.id
        let container = container
        let engine = SyncEngine(modelContainer: container)
        let outcome = await engine.drain(
            using: api {
                await MainActor.run {
                    let log = WorkoutLog(context: container.mainContext)
                    if let running = log.activeWorkout(), running.id == id {
                        log.saveNote("Left shoulder", on: running)
                    }
                }
            },
            athleteID: AthleteID()
        )
        #expect(outcome == .sent(count: 1, remaining: 1))
        #expect(entries == 1)
    }

    @Test("a refused change waits a day, says why, and Sync now makes it due again")
    func refused() async throws {
        _ = log.start(at: .now.addingTimeInterval(-60))
        let engine = SyncEngine(modelContainer: container)
        let transport = FailingTransport(error: APIError.rejected(status: 422, message: nil))
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: transport)
        let now = Date.now
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now)
        let waiting = await engine.waiting()
        #expect(waiting.trouble == .refused)
        #expect((waiting.nextAttempt ?? now) > now.addingTimeInterval(80_000))

        await engine.makeAllDue(now: now)
        let due = try #require(await engine.waiting().nextAttempt)
        #expect(abs(due.timeIntervalSince(now)) < 0.01)
    }

    @Test("a pass stopped halfway costs the change nothing")
    func stopped() async throws {
        _ = log.start(at: .now.addingTimeInterval(-60))
        let engine = SyncEngine(modelContainer: container)
        let api = TopsetAPI(
            baseURL: URL(filePath: "/"), token: "dev", transport: FailingTransport(error: URLError(.cancelled)))
        let now = Date.now
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now)
        let entry = try #require(try container.mainContext.fetch(FetchDescriptor<OutboxEntry>()).first)
        #expect(entry.attempts == 0)
        #expect(entry.failure == nil)
        #expect(entry.notBefore <= now)
    }

    @Test("no connection files the change as offline and retries in seconds")
    func offline() async throws {
        _ = log.start(at: .now.addingTimeInterval(-60))
        let engine = SyncEngine(modelContainer: container)
        let api = TopsetAPI(
            baseURL: URL(filePath: "/"), token: "dev",
            transport: FailingTransport(error: URLError(.notConnectedToInternet)))
        let now = Date.now
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now)
        let waiting = await engine.waiting()
        #expect(waiting.trouble == .offline)
        let next = try #require(waiting.nextAttempt)
        #expect(abs(next.timeIntervalSince(now) - 5) < 0.01)
    }

    @Test("a new program from an AI arrives, past a draft the phone can't read and reads that fail")
    func draftArrives() async throws {
        let program = #"""
            {"id":"prp_01M9M929YC7NNV8DWGCRZ19M85","created_at":"2026-12-12T04:44:33.087Z",
             "author":{"kind":"ai","connection_id":"con_01M8QEDC000000000000000001","name":"Claude"},
             "program_id":"prg_01M9M929Y5PNCYWPP986QTWVR3","title":"8-week strength starter",
             "reason":"Starter block from your lifts.","status":"pending","expires_at":"2026-12-26T04:44:33.087Z",
             "diff":{"from_version":null,"to_version":1,"effective_from_week":1,"items":[],"unchanged":null},
             "kind":"new_program",
             "payload":{"name":"8-week strength starter","goal":"strength","weeks":8,"start_on":"2026-12-14",
               "deload":{"weeks":[4,8],"sets_delta":-1,"load_pct":-10},"progression":{"kind":"double"},
               "days":[{"name":"Squat + Bench","weekday":"mon","prescriptions":[
                 {"exercise_id":"back-squat","sets":3,"reps":{"min":5,"max":5},
                  "target":{"kind":"load","load_lb":225},"rpe":{"min":7,"max":8}}]}]}}
            """#
        let future = #"{"id":"prp_01M9M929YC7NNV8DWGCRZ19M86","kind":"a_kind_from_the_future"}"#
        let transport = DraftsOnlyTransport(proposals: #"{"proposals":[\#(future),\#(program)]}"#)
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: transport)

        _ = await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())

        let drafts = try container.mainContext.fetch(FetchDescriptor<Proposal>())
        #expect(drafts.map(\.id) == ["prp_01M9M929YC7NNV8DWGCRZ19M85"])
        #expect(drafts.first?.record?.title == "8-week strength starter")
    }
}
